#!/usr/bin/env bash
# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
# Full smoke test for the split exit (root). Read-only except sysctl reads.
# Exit 0 only if every check passes.
set -uo pipefail
FAIL=0
ok()   { printf 'ok   %s\n' "$1"; }
bad()  { printf 'FAIL %s\n' "$1"; FAIL=1; }

echo "--- [1] units (active + enabled) ---"
for u in usque-nativetun.service "wg-quick@proton.service" tailscaled.service; do
	a="$(systemctl is-active "$u" 2>/dev/null || echo unknown)"
	e="$(systemctl is-enabled "$u" 2>/dev/null || echo unknown)"
	[[ $a == active && $e == enabled* ]] && ok "$u active+enabled" || bad "$u active=$a enabled=$e"
done

echo "--- [2] tailscale identity + exit-node advertisement ---"
tailscale status >/dev/null 2>&1 && ok "tailscale logged in" || bad "tailscale logged out"
TSIP="$(tailscale ip -4 2>/dev/null | head -1)"; TSIP6="$(tailscale ip -6 2>/dev/null | head -1)"
[[ -n ${TSIP:-} ]] && ok "tailscale v4 $TSIP" || bad "no tailscale v4"
[[ -n ${TSIP6:-} ]] && ok "tailscale v6 $TSIP6" || bad "no tailscale v6"
tailscale status 2>/dev/null | head -6
sysctl -n net.ipv4.ip_forward | grep -q 1 && ok "v4 forwarding" || bad "v4 forwarding off"
sysctl -n net.ipv6.conf.all.forwarding | grep -q 1 && ok "v6 forwarding" || bad "v6 forwarding off"

echo "--- [3] interfaces ---"
for i in proton tun0 tailscale0; do
	ip -o link show "$i" >/dev/null 2>&1 && ok "iface $i up" || bad "iface $i missing"
done
TUN_IF="$(ls /sys/class/net/ | grep -E '^tun[0-9]+$' | head -1)"

echo "--- [4] routing table ---"
ip route show default | grep -q "dev $TUN_IF" && ok "default v4 via $TUN_IF" || bad "default v4: $(ip route show default)"
ip -6 route show default | grep -q "dev $TUN_IF" && ok "default v6 via $TUN_IF" || bad "default v6 missing"
ip route get 142.250.190.78 | grep -q "dev proton" && ok "google v4 via proton" || bad "google v4 route"
ip route get 1.1.1.1 | grep -q "dev $TUN_IF" && ok "non-google v4 via $TUN_IF" || bad "non-google route"
ip -6 route get 2a00:1450:4001:800::200e 2>/dev/null | grep -q "dev proton" && ok "google v6 via proton" || bad "google v6 route"
ip route show | grep -q "162.159.198.2.*via.*dev ens3\|via .* dev ens3" && ok "endpoint/SSH pins via ens3" || bad "no ens3 pins"

echo "--- [5] egress ---"
[[ $(curl -4 -s -o /dev/null -w '%{http_code}' --max-time 15 --interface proton https://www.google.com/generate_204) == 204 ]] && ok "google v4 via proton 204" || bad "google v4 via proton"
[[ $(curl -6 -s -o /dev/null -w '%{http_code}' --max-time 15 --interface proton https://www.google.com/generate_204) == 204 ]] && ok "google v6 via proton 204" || bad "google v6 via proton"
W4="$(curl -4 -s --max-time 15 --interface "$TUN_IF" https://cloudflare.com/cdn-cgi/trace | grep -E '^warp=')"
[[ $W4 == "warp=on" ]] && ok "warp v4 on" || bad "warp v4: $W4"
W6="$(curl -6 -s --max-time 15 --interface "$TUN_IF" https://cloudflare.com/cdn-cgi/trace | grep -E '^warp=')"
[[ $W6 == "warp=on" ]] && ok "warp v6 on" || bad "warp v6: $W6"

echo "--- [6] DNS (host resolver untouched) ---"
getent ahosts www.google.com >/dev/null && ok "DNS resolves" || bad "DNS broken"
grep -q '^nameserver' /etc/resolv.conf && ok "resolv.conf intact: $(grep '^nameserver' /etc/resolv.conf | head -1)" || bad "resolv.conf empty"

echo "--- [7] tunnels health ---"
HS="$(wg show proton latest-handshakes 2>/dev/null | awk '{print $2}')"
NOW="$(date +%s)"
AGE=$((NOW - HS))
[[ $AGE -lt 300 ]] && ok "proton handshake ${AGE}s ago" || bad "proton handshake stale (${AGE}s)"
journalctl -u usque-nativetun.service --no-pager --since "10 min ago" 2>/dev/null | grep -qi "error\|failed" && bad "usque errors in last 10min" || ok "usque log clean(10m)"

echo "--- [8] ssh safety ---"
ss -Htn state established '( sport = :22 )' | grep -q . && ok "ssh session alive" || bad "no ssh session?!"

[[ $FAIL -eq 0 ]] && echo SMOKE-ALL-PASSED || { echo SMOKE-FAILED; exit 1; }
