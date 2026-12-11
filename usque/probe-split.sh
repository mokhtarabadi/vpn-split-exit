#!/usr/bin/env bash
# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
# Verify the split: Google via Proton, everything else via WARP,
# on v4 and v6, for host-local traffic (exit-node peers inherit the host
# routing table, so this also proves the exit path).
#
# Run as root for `wg` stats; route/curl checks work unprivileged too.
#   sudo bash probe-split.sh
set -euo pipefail

TUN_IF="$(ls /sys/class/net/ 2>/dev/null | grep -E '^tun[0-9]+$' | head -1 || true)"
FAIL=0
if [[ -z ${TUN_IF:-} ]]; then
	echo "FAIL no tun interface (usque tunnel down?)"; FAIL=1; TUN_IF="tun0"
fi
check() { # $1 = label, $2 = actual, $3 = expected-substring
	if [[ $2 == *"$3"* ]]; then printf 'ok   %-28s %s\n' "$1" "$2"; else printf 'FAIL %-28s %s (want *%s*)\n' "$1" "$2" "$3"; FAIL=1; fi
}

echo "--- interfaces ---"
ip -o link show 2>/dev/null | grep -E 'proton|tun[0-9]|tailscale' || echo "(no proton/tun/tailscale interfaces?)"

echo "--- routing ---"
R_GV4="$(ip route get 142.250.190.78 2>/dev/null || true)"
check "google v4 -> proton" "$(printf '%s\n' "$R_GV4" | head -n 1)" "proton"
R_NGV4="$(ip route get 1.1.1.1 2>/dev/null || true)"
check "non-google v4 -> warp-tun" "$(printf '%s\n' "$R_NGV4" | head -n 1)" "dev $TUN_IF"
R_DEF4="$(ip route show default 2>/dev/null || true)"
check "default v4 -> warp-tun" "$(printf '%s\n' "$R_DEF4" | head -n 1)" "dev $TUN_IF"
R_DEF6="$(ip -6 route show default 2>/dev/null || true)"
if [[ -n $R_DEF6 ]]; then
	check "default v6 -> warp-tun" "$(printf '%s\n' "$R_DEF6" | head -n 1)" "dev $TUN_IF"
	R_GV6="$(ip -6 route get 2a00:1450:4001:800::200e 2>/dev/null || true)"
	check "google v6 -> proton" "$(printf '%s\n' "$R_GV6" | head -n 1)" "proton"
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

echo "--- services & forwarding ---"
for u in wg-quick@proton.service usque-nativetun.service tailscaled.service usque-ssh-link.service; do
	a="$(systemctl is-active "$u" 2>/dev/null || echo unknown)"
	e="$(systemctl is-enabled "$u" 2>/dev/null || echo unknown)"
	if [[ $a == active && $e == enabled* ]]; then
		printf 'ok   %-28s active=%-10s enabled=%s\n' "$u" "$a" "$e"
	else
		printf 'FAIL %-28s active=%-10s enabled=%s\n' "$u" "$a" "$e"
		FAIL=1
	fi
done
check "v4 ip_forward" "$(sysctl -n net.ipv4.ip_forward 2>/dev/null || echo 0)" "1"
check "v6 forwarding" "$(sysctl -n net.ipv6.conf.all.forwarding 2>/dev/null || echo 0)" "1"
if command -v tailscale >/dev/null 2>&1; then
	if tailscale status >/dev/null 2>&1; then
		TS_OUT="$(tailscale status 2>/dev/null || true)"
		printf '%s\n' "$TS_OUT" | head -n 5
	else
		echo "(tailscale installed, logged out: run tailscale up)"
	fi
else
	echo "(tailscale not installed)"
fi

echo "--- dns & ssh ---"
RES_LINE="$(grep '^nameserver' /etc/resolv.conf 2>/dev/null || true)"
if [[ -n $RES_LINE ]]; then
	echo "ok   resolv.conf intact: $(printf '%s\n' "$RES_LINE" | head -n 1)"
else
	echo "FAIL resolv.conf empty"; FAIL=1
fi
ss -Htn state established '( sport = :22 )' 2>/dev/null | grep -q . && echo "ok   ssh session alive" || echo "info no active ssh session"

[[ $FAIL -eq 0 ]] && echo ALL-CHECKS-PASSED || { echo SOME-CHECKS-FAILED; exit 1; }
