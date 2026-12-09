#!/usr/bin/env bash
# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
# One-shot proof: what IP does the internet see when traffic exits the Proton tunnel?
# Temporarily adds 1.1.1.1 to the peer's AllowedIPs and routes it via the tunnel,
# asks Cloudflare's trace endpoint, then restores the Google-only configuration.
#
# Run as root: sudo bash /home/mohammad/vpn/proton/probe-egress.sh
set -euo pipefail

IFACE=proton
CONF=/etc/wireguard/proton.conf

[[ $EUID -eq 0 ]] || {
	printf 'error: run as root\n' >&2
	exit 1
}
wg show "$IFACE" >/dev/null 2>&1 || {
	printf 'error: %s is not up\n' "$IFACE" >&2
	exit 1
}

PUB=$(wg show "$IFACE" peers | head -1)
ORIG=$(sed -n 's/^AllowedIPs = //p' "$CONF" | head -1)
[[ -n $PUB && -n $ORIG ]] || {
	printf 'error: cannot read peer or AllowedIPs\n' >&2
	exit 1
}

cleanup() {
	ip route del 1.1.1.1/32 dev "$IFACE" 2>/dev/null || true
	wg set "$IFACE" peer "$PUB" allowed-ips "$ORIG"
}
trap cleanup EXIT

wg set "$IFACE" peer "$PUB" allowed-ips "$ORIG, 1.1.1.1/32"
ip route add 1.1.1.1/32 dev "$IFACE"
sleep 1

printf -- '--- egress through tunnel ---\n'
curl -s --max-time 15 https://1.1.1.1/cdn-cgi/trace | grep -E '^(ip|loc|colo|warp)=' || printf 'trace failed\n'

printf -- '\n--- handshake / transfer ---\n'
wg show "$IFACE" latest-handshakes
wg show "$IFACE" transfer
