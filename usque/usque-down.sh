#!/usr/bin/env bash
# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
# usque on-disconnect hook: fall back to the physical uplink.
#
# Restores the ens3 default from the gateway stored by usque-up.sh, so a
# tunnel loss does not leave the box (or the Tailscale exit traffic) without
# a default route. Idempotent.
set -euo pipefail

IFACE="${USQUE_IFACE:-unknown}"

if [[ -f /run/usque-gw ]]; then
	read -r GW DEV < /run/usque-gw
	if [[ -n ${GW:-} && -n ${DEV:-} ]]; then
		ip route replace default via "$GW" dev "$DEV" || true
		echo "hook[disconnect]: default restored via $GW dev $DEV"
		exit 0
	fi
fi

# Fallback: DHCP-provided gateway is usually still valid.
GW="$(ip route show 2>/dev/null | awk '/scope link/ {print $1}' | head -1)"
echo "hook[disconnect]: no stored gateway; manual check needed (iface $IFACE)" >&2
exit 0
