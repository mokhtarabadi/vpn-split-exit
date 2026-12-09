#!/usr/bin/env bash
# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
# Tear down the Proton WireGuard tunnel.
#
#   sudo bash down.sh
#
# If the systemd unit owns the tunnel, this stops the unit (so systemd state and
# the interface do not disagree); otherwise it falls back to wg-quick.
set -euo pipefail

IFACE=proton
UNIT="wg-quick@${IFACE}.service"

[[ $EUID -eq 0 ]] || {
	printf 'error: run as root (sudo bash %s)\n' "$0" >&2
	exit 1
}

if systemctl is-active --quiet "$UNIT" 2>/dev/null; then
	printf 'stopping %s\n' "$UNIT"
	systemctl stop "$UNIT"
elif wg show "$IFACE" >/dev/null 2>&1; then
	wg-quick down "$IFACE"
else
	printf 'tunnel %s is not up\n' "$IFACE"
fi

printf '\n--- egress after teardown ---\n'
curl -s --max-time 12 https://ipinfo.io/json || printf 'egress check failed\n'
