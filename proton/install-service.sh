#!/usr/bin/env bash
# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
# Install and enable the boot-persistent Proton split tunnel.
#
#   sudo bash install-service.sh
#
# Uses the distribution unit wg-quick@.service with a drop-in that re-renders
# /etc/wireguard/proton.conf before wg-quick reads it. Re-running this script is
# safe: it refreshes the drop-in, re-renders the config and restarts the unit.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IFACE=proton
UNIT="wg-quick@${IFACE}.service"
DROPIN_DIR="/etc/systemd/system/${UNIT}.d"
TEMPLATE="$DIR/systemd/10-split-tunnel.conf.in"

die() {
	printf 'error: %s\n' "$*" >&2
	exit 1
}

[[ $EUID -eq 0 ]] || die "run as root (sudo bash $0)"
command -v systemctl >/dev/null 2>&1 || die "systemd not available"
command -v wg-quick >/dev/null 2>&1 || die "wireguard-tools missing: sudo apt install -y wireguard-tools"
[[ -f $DIR/proton.conf ]] || die "no Proton config at $DIR/proton.conf — download one from account.protonvpn.com"
[[ -f $TEMPLATE ]] || die "missing template $TEMPLATE"
systemctl cat "$UNIT" >/dev/null 2>&1 || die "unit $UNIT not found (is wireguard-tools installed?)"

bash "$DIR/render-config.sh" "$DIR/proton.conf"

install -d -m 755 "$DROPIN_DIR"
sed "s|@DIR@|$DIR|g" "$TEMPLATE" >"$DROPIN_DIR/10-split-tunnel.conf"
chmod 644 "$DROPIN_DIR/10-split-tunnel.conf"

systemctl daemon-reload

# Hand ownership to systemd: drop a tunnel started manually by up.sh.
if wg show "$IFACE" >/dev/null 2>&1; then
	printf 'taking over the manual tunnel\n'
	wg-quick down "$IFACE" >/dev/null 2>&1 || true
fi

systemctl enable "$UNIT" >/dev/null
systemctl restart "$UNIT"
sleep 3

printf '\n--- installed ---\n'
printf 'enabled: %s\n' "$(systemctl is-enabled "$UNIT" 2>/dev/null || echo unknown)"
printf 'active : %s\n' "$(systemctl is-active "$UNIT" 2>/dev/null || echo unknown)"
printf 'unit   : %s\n' "$UNIT"
printf 'dropin : %s\n' "$DROPIN_DIR/10-split-tunnel.conf"

printf '\n--- tunnel ---\n'
wg show "$IFACE" 2>/dev/null | sed -n '1,14p' || printf 'interface not up\n'

printf '\n--- routes ---\n'
printf 'default          : %s\n' "$(ip route show default | head -1)"
printf 'google route cnt : %s\n' "$(ip route 2>/dev/null | grep -c "dev $IFACE")"
printf '142.250.190.78   : %s\n' "$(ip route get 142.250.190.78 2>/dev/null | head -1)"

printf '\n--- reachability ---\n'
for host in generativelanguage.googleapis.com accounts.google.com; do
	printf '%-38s %s\n' "$host" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 12 "https://$host" || echo fail)"
done

printf '\nreboot to confirm persistence, or run: systemctl restart %s\n' "$UNIT"
