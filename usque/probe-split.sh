#!/usr/bin/env bash
# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
# Verify the split: Google/Spotify via Proton, everything else via WARP,
# on v4 and v6, for host-local traffic (exit-node peers inherit the host
# routing table, so this also proves the exit path).
#
# Run as root for `wg` stats; route/curl checks work unprivileged too.
#   sudo bash probe-split.sh
set -uo pipefail

TUN_IF="$(ls /sys/class/net/ 2>/dev/null | grep -E '^tun[0-9]+$' | head -1)"
if [[ -z ${TUN_IF:-} ]]; then
	echo "FAIL no tun interface (usque tunnel down?)"; FAIL=1; TUN_IF="tun0"
fi
FAIL=0
check() { # $1 = label, $2 = actual, $3 = expected-substring
	if [[ $2 == *"$3"* ]]; then printf 'ok   %-28s %s\n' "$1" "$2"; else printf 'FAIL %-28s %s (want *%s*)\n' "$1" "$2" "$3"; FAIL=1; fi
}

echo "--- interfaces ---"
ip -o link show | grep -E 'proton|tun[0-9]|tailscale' || echo "(no proton/tun/tailscale interfaces?)"

echo "--- routing ---"
check "google v4 -> proton" "$(ip route get 142.250.190.78 2>/dev/null | head -1)" "proton"
check "non-google v4 -> warp-tun" "$(ip route get 1.1.1.1 2>/dev/null | head -1)" "dev $TUN_IF"
check "default v4 -> warp-tun" "$(ip route show default 2>/dev/null | head -1)" "dev $TUN_IF"
if ip -6 route show default 2>/dev/null | grep -q .; then
	check "default v6 -> warp-tun" "$(ip -6 route show default 2>/dev/null | head -1)" "dev $TUN_IF"
	check "google v6 -> proton" "$(ip -6 route get 2a00:1450:4001:800::200e 2>/dev/null | head -1)" "proton"
else
	echo "FAIL no IPv6 default route"; FAIL=1
fi

echo "--- egress (interface-bound) ---"
echo -n "google v4 via proton (expect 204): "; curl -4 -s -o /dev/null -w '%{http_code}\n' --max-time 15 --interface proton https://www.google.com/generate_204 2>/dev/null || { echo FAIL; FAIL=1; }
echo -n "google v6 via proton (expect 204): "; curl -6 -s -o /dev/null -w '%{http_code}\n' --max-time 15 --interface proton https://www.google.com/generate_204 2>/dev/null || { echo "(v6-via-proton FAIL)"; FAIL=1; }
echo -n "warp v4 exit (expect Cloudflare trace): "; curl -4 -s --max-time 15 --interface "$TUN_IF" https://cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -E '^(ip|loc|colo|warp)=' || { echo FAIL; FAIL=1; }
echo -n "warp v6 exit: "; curl -6 -s --max-time 15 --interface "$TUN_IF" https://cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -E '^(ip|loc|colo|warp)=' || { echo "(v6-via-tun FAIL)"; FAIL=1; }
echo "--- proton handshake ---"
wg show proton latest-handshakes 2>/dev/null || echo "(wg needs root)"

echo "--- services ---"
systemctl is-active wg-quick@proton.service usque-nativetun.service 2>/dev/null || true
command -v tailscale >/dev/null && tailscale status 2>/dev/null | head -5 || echo "(tailscale installed, logged out: run tailscale up)"

[[ $FAIL -eq 0 ]] && echo ALL-CHECKS-PASSED || { echo SOME-CHECKS-FAILED; exit 1; }
