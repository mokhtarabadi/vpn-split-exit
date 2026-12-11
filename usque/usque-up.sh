#!/usr/bin/env bash
# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
# usque on-connect hook: install the split routing.
#
# Invoked by `usque nativetun --on-connect` on EVERY connect/reconnect with:
#   USQUE_IFACE     tun interface name (e.g. tun0)
#   USQUE_IPV4/6    internal WARP addresses (informational here)
#   USQUE_ENDPOINT  MASQUE endpoint address the tunnel uses
#
# Design (host stays reachable):
#   - The host default route stays via ens3 in the MAIN table until the very
#     last step. Endpoint pins + established-SSH pins are installed FIRST,
#     so flipping the default cannot lock out the current SSH session.
#   - Google stays on Proton (more-specific wg-quick routes win over
#     the tunnel default by longest-prefix match); re-asserted here in case
#     Proton restarted after usque.
# Must be idempotent: use `ip route replace`.
set -euo pipefail

IFACE="${USQUE_IFACE:?USQUE_IFACE not set}"
ENDPOINT="${USQUE_ENDPOINT:-}"

GW="$(ip route show default | awk '/^default via / {print $3; exit}')"
DEV="$(ip route show default | awk '/^default via / {print $5; exit}')"
if [[ -z ${GW:-} || -z ${DEV:-} ]]; then
	# No ens3 default (already flipped by an earlier run?): recover gateway
	# from the stored file, else from DHCP lease, else fail loudly.
	if [[ -f /run/usque-gw ]]; then
		read -r GW DEV < /run/usque-gw
	fi
	[[ -n ${GW:-} && -n ${DEV:-} ]] || { echo "hook[connect]: no gateway found" >&2; exit 1; }
fi
echo "$GW $DEV" > /run/usque-gw

pin_host_via_gw() {
	# $1 = IP, IP:port, hostname or hostname:port (USQUE_ENDPOINT carries
	# IP:port, e.g. 162.159.198.2:443). Never fatal: a bad pin must not
	# abort the cutover (set -e would otherwise kill the whole hook).
	local host="$1" iphost
	[[ -z $host ]] && return 0
	# Strip a trailing :port from IPv4/hostnames (not from bare IPv6: a
	# bracketed [v6]:port form is unwrapped too).
	if [[ $host =~ ^\[([0-9a-fA-F:]+)\](:[0-9]+)?$ ]]; then
		iphost="${BASH_REMATCH[1]}"
	elif [[ $host =~ ^([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)(:[0-9]+)?$ ]]; then
		iphost="${BASH_REMATCH[1]}"
	elif [[ $host =~ ^[0-9a-fA-F:]+$ && $host == *:* ]]; then
		iphost="$host" # bare IPv6, no port possible without brackets
	elif [[ $host =~ ^([^:]+)(:[0-9]+)?$ ]]; then
		iphost="${BASH_REMATCH[1]}"
	else
		echo "hook[connect]: WARN cannot parse endpoint '$host', skipping pin" >&2
		return 0
	fi
	if [[ $iphost == *:* ]]; then
		ip -6 route replace "$iphost/128" via "$GW" dev "$DEV" || echo "hook[connect]: WARN pin $iphost failed" >&2
	elif [[ $iphost =~ ^[0-9.]+$ ]]; then
		ip route replace "$iphost/32" via "$GW" dev "$DEV" || echo "hook[connect]: WARN pin $iphost failed" >&2
	else
		for ip in $(getent ahostsv4 "$iphost" 2>/dev/null | awk '{print $1}' | sort -u); do
			ip route replace "$ip/32" via "$GW" dev "$DEV" || echo "hook[connect]: WARN pin $ip failed" >&2
		done
	fi
	return 0
}

# 1. Keep the tunnel underlay itself off the tunnel (avoids a routing loop
#    on reconnect and keeps MASQUE signalling on the physical link).
[[ -n $ENDPOINT ]] && pin_host_via_gw "$ENDPOINT"

# 2. Keep the Proton WireGuard endpoint off the tunnel too (Proton rides the
#    physical link; only its AllowedIPs payloads use the tunnel interface).
PROTON_CONF="/etc/wireguard/proton.conf"
if [[ -f $PROTON_CONF ]]; then
	EP="$(sed -n 's/^Endpoint[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | cut -d: -f1 | tr -d '[]')"
	[[ -n $EP ]] && pin_host_via_gw "$EP"
fi

# 3. SSH guard: pin every currently-established SSH peer so existing (and new)
#    SSH sessions survive the default-route flip.
while read -r peer; do
	[[ -n $peer ]] && { ip route replace "$peer/32" via "$GW" dev "$DEV" || echo "hook[connect]: WARN ssh pin $peer failed" >&2; }
done < <(ss -Htn state established '( sport = :22 )' 2>/dev/null | awk '{print $5}' | cut -d: -f1 | sort -u)

# 4. Flip the defaults through the WARP tunnel (last step, after all pins).
ip route replace default dev "$IFACE"
if ip -6 route show default 2>/dev/null | grep -q .; then
	ip -6 route replace default dev "$IFACE"
else
	ip -6 route add default dev "$IFACE"
fi

# 5. Re-assert Proton specifics (in case Proton came up after usque).
if [[ -f $PROTON_CONF ]] && wg show proton >/dev/null 2>&1; then
	while read -r cidr; do
		[[ -n $cidr ]] && ip route replace "$cidr" dev proton 2>/dev/null || true
	done < <(sed -n 's/^AllowedIPs[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | tr ',' '\n' | grep -v ':' | awk '{$1=$1};1')
	while read -r cidr6; do
		[[ -n $cidr6 ]] && ip -6 route replace "$cidr6" dev proton 2>/dev/null || true
	done < <(sed -n 's/^AllowedIPs[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | tr ',' '\n' | grep ':' | awk '{$1=$1};1')
fi

# 6. Loose reverse-path filtering on tunnel interfaces (asymmetric paths are
#    normal here: out via tun, control via ens3).
for i in "$IFACE" proton tailscale0; do
	[[ -e /proc/sys/net/ipv4/conf/$i/rp_filter ]] && echo 2 > /proc/sys/net/ipv4/conf/$i/rp_filter || true
done

echo "hook[connect]: default via $IFACE (gw $GW dev $DEV pinned)"
