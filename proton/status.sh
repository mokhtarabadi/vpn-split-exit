#!/usr/bin/env bash
# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
# Show the Proton split-tunnel state in one screen.
#
#   sudo bash status.sh
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IFACE=proton
UNIT="wg-quick@${IFACE}.service"

printf '=== unit ===\n'
printf 'enabled : %s\n' "$(systemctl is-enabled "$UNIT" 2>/dev/null || echo unknown)"
printf 'active  : %s\n' "$(systemctl is-active "$UNIT" 2>/dev/null || echo unknown)"

printf '\n=== interface ===\n'
if [[ $EUID -eq 0 ]]; then
	if wg show "$IFACE" >/dev/null 2>&1; then
		WG_OUT="$(wg show "$IFACE" 2>/dev/null || true)"
		printf '%s\n' "$WG_OUT" | sed -n '1,14p'
	else
		printf 'tunnel %s is not up\n' "$IFACE"
	fi
else
	printf 'run as root for wg stats (sudo bash %s)\n' "$0"
fi

printf '\n=== default route ===\n'
DEF_ROUTE="$(ip route show default 2>/dev/null || true)"
printf '%s\n' "${DEF_ROUTE:-none}" | head -n 1
printf '\n=== google routes ===\n'
printf 'count : %s\n' "$(ip route 2>/dev/null | grep -c "dev $IFACE" || true)"
GOOGLE_ROUTE="$(ip route get 142.250.190.78 2>/dev/null || true)"
printf '142.250.190.78 -> %s\n' "$(printf '%s\n' "${GOOGLE_ROUTE:-(no route)}" | head -n 1)"

printf '\n=== reachability ===\n'
for host in generativelanguage.googleapis.com cloudcode-pa.googleapis.com accounts.google.com; do
	printf '%-38s %s\n' "$host" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "https://$host" 2>/dev/null || echo fail)"
done

printf '\n=== config source ===\n'
ALLOWED_LINE="$(sed -n 's/^AllowedIPs = //p' /etc/wireguard/proton.conf 2>/dev/null || true)"
printf '%s...\n' "$(printf '%s\n' "${ALLOWED_LINE:-(none)}" | head -n 1 | cut -c1-90)"
