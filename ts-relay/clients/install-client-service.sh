#!/usr/bin/env bash
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
# Repo-only installer for Linux users who want to run the Tailscale client
# config as a systemd service. NOT for the exit-node host (the unit conflicts
# with mihomo.service) and NOT for phones (the Android app owns its VpnService).
# Validate-only by default; ENABLE_MIHOMO_CLIENT=1 also enables/starts.
# Must run as root: sudo bash ts-relay/clients/install-client-service.sh
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "ERROR: must run as root" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MIHOMO_BIN="${MIHOMO_BIN:-/usr/local/bin/mihomo}"
CLIENT_DIR="/etc/mihomo-client"
CONFIG_SRC="$SCRIPT_DIR/mihomo-tailscale.yaml"
CONFIG_DST="$CLIENT_DIR/config.yaml"
UNIT_DST="/etc/systemd/system/mihomo-tailscale.service"

[ -x "$MIHOMO_BIN" ] || {
  echo "ERROR: $MIHOMO_BIN not found. Install Mihomo first (mihomo/install-service.sh) or set MIHOMO_BIN." >&2
  exit 1
}

install -d -m 0750 "$CLIENT_DIR" "$CLIENT_DIR/ruleset"

# Never overwrite a live config: it holds the Tailscale auth key and tsnet state.
if [ ! -f "$CONFIG_DST" ]; then
  install -m 0600 "$CONFIG_SRC" "$CONFIG_DST"
  echo "Installed template config: $CONFIG_DST"
  echo "Edit it and replace auth-key (tskey-auth-xxxx) before starting."
else
  echo "Keeping existing config: $CONFIG_DST"
fi

if grep -q 'tskey-auth-xxxx' "$CONFIG_DST"; then
  echo "ERROR: auth-key is still the placeholder in $CONFIG_DST; edit it, then re-run." >&2
  exit 1
fi

"$MIHOMO_BIN" -t -d "$CLIENT_DIR" -f "$CONFIG_DST" >/dev/null 2>&1 \
  && echo "Config test: OK" \
  || { echo "ERROR: config failed mihomo -t; aborting install." >&2; exit 1; }

install -m 0644 "$SCRIPT_DIR/mihomo-tailscale.service" "$UNIT_DST"
systemctl daemon-reload
echo "Unit installed: $UNIT_DST"

if systemctl is-active --quiet mihomo-tailscale.service; then
  systemctl restart mihomo-tailscale.service
  sleep 2
  echo "mihomo-tailscale.service was running: restarted. active=$(systemctl is-active mihomo-tailscale.service)"
elif [ "${ENABLE_MIHOMO_CLIENT:-0}" = "1" ]; then
  systemctl enable --now mihomo-tailscale.service
  echo "mihomo-tailscale.service enabled and started."
else
  cat <<'NEXT_STEPS'
Validate-only install complete. The client service is NOT started.
Before enabling:
  1. Confirm this host is NOT the exit node (the unit conflicts with mihomo.service).
  2. Confirm the Tailscale auth key and exit-node in /etc/mihomo-client/config.yaml.
Then enable:
  sudo systemctl enable --now mihomo-tailscale.service
  ip -6 addr show dev mihomo0   # TUN IPv6 address must be present
Rollback:
  sudo systemctl disable --now mihomo-tailscale.service
NEXT_STEPS
fi
