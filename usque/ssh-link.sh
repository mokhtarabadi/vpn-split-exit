#!/usr/bin/env bash
# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
# ssh-link.sh: keep inbound SSH reachable after the default route flips to the
# tunnel. usque-up.sh (step 3) pins only *currently-established* SSH peers, so
# SSH from new/roaming peer IPs (mobile carriers, new sessions after the flip)
# stalls: replies leave via the tunnel default and the handshake never
# completes. This script installs a reply-path policy route for ALL
# locally-generated TCP with source-port 22: marked packets (0x2) use table 101
# (default via the physical gateway), so SYN-ACKs always leave via ens3.
# Scope: SSH only. Independent from ts-relay's table 100 / mark 0x1 on purpose
# (no cross-repo coupling).
# Idempotent: `ip route replace`, `ip rule add ... || true`, iptables -C/-I guard.
set -euo pipefail

IFACE="${IFACE:-ens3}"
TABLE=101
MARK="0x2"

GW="${GW:-}"
if [[ -z ${GW:-} ]]; then
	GW="$(ip route show table main | awk -v dev="$IFACE" '$0 ~ "via .* dev " dev {print $3; exit}')"
fi
if [[ -z ${GW:-} && -f /run/usque-gw ]]; then
	read -r GW _DEV < /run/usque-gw || true
	GW="${GW:-}"
fi
if [[ -z ${GW:-} ]]; then
	echo "ssh-link: ERROR: no gateway found on $IFACE (and no /run/usque-gw)" >&2
	exit 1
fi

ip route replace default via "$GW" dev "$IFACE" table $TABLE
ip rule add priority 1001 fwmark $MARK lookup $TABLE 2>/dev/null || true
ip rule show | grep -q "fwmark 0x2 lookup 101" || { echo "ssh-link: ERROR: rule 1001 missing" >&2; exit 1; }
iptables -t mangle -C OUTPUT -p tcp --sport 22 -j MARK --set-mark $MARK 2>/dev/null \
	|| iptables -t mangle -I OUTPUT -p tcp --sport 22 -j MARK --set-mark $MARK

echo "ssh-link: OK gw=$GW dev=$IFACE (sport 22 -> table $TABLE)"
