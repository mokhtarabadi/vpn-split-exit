#!/usr/bin/env bash
# Sibling Docs: mihomo/README.md | Decisions: mihomo/DECISIONS.md
# Root install: pinned Mihomo binary (checksum-verified) + rendered config +
# systemd unit. Validate-only by default; ENABLE_MIHOMO=1 also enables/starts.
# Must run as root (sudo bash mihomo/install-service.sh from repo root).
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "ERROR: must run as root" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"
VERSION="v1.19.34"
ASSET="mihomo-linux-amd64-compatible-v1.19.34.gz"
ASSET_URL="https://github.com/MetaCubeX/mihomo/releases/download/${VERSION}/${ASSET}"
EXPECTED_SHA256="2763f5b414527f7baf6dc57e3f82f3ab561eedf34bfd7c2f2cde1f7e592efe06"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if /usr/local/bin/mihomo -v 2>/dev/null | grep -q "$VERSION"; then
  echo "Mihomo $VERSION already installed: /usr/local/bin/mihomo (skipping download)"
else
GZ_FILE="$TMP_DIR/$ASSET"
if [ -f "$REPO_ROOT/staging/$ASSET" ]; then
  echo "Using staged asset: staging/$ASSET"
  GZ_FILE="$REPO_ROOT/staging/$ASSET"
else
  echo "Downloading $ASSET ..."
  curl -fsSL -m 300 -o "$GZ_FILE" "$ASSET_URL"
fi
printf '%s  %s\n' "$EXPECTED_SHA256" "$GZ_FILE" | sha256sum -c -

gunzip -c "$GZ_FILE" > "$TMP_DIR/mihomo"
install -m 0755 "$TMP_DIR/mihomo" /usr/local/bin/mihomo
echo "Installed /usr/local/bin/mihomo ($VERSION)"
fi
/usr/local/bin/mihomo -v 2>/dev/null | head -1 || true

install -d -m 0700 /etc/mihomo /etc/mihomo/rules /etc/mihomo/providers

# WARP egress uses Mihomo's native type: masque outbound (ADR-010) reading
# root-owned /etc/usque/config.json; no separate usque-warp-socks daemon.
[ -r /etc/usque/config.json ] || {
  echo "ERROR: /etc/usque/config.json missing (WARP MASQUE account data)." >&2
  exit 1
}
# Service user must exist before any chown below (fresh-host safe).
if ! id -u cloudflared >/dev/null 2>&1; then
  useradd --system --no-create-home --shell /usr/sbin/nologin cloudflared
  echo "Created system user: cloudflared"
fi
install -d -m 0755 /etc/systemd/system/cloudflared.service.d
install -m 0644 "$SCRIPT_DIR/cloudflared-user.conf" /etc/systemd/system/cloudflared.service.d/user.conf
if [ -f /etc/cloudflared/token ]; then
  chgrp cloudflared /etc/cloudflared/token
  chmod 0640 /etc/cloudflared/token
fi
if [ -d /etc/cloudflared ]; then
  chgrp cloudflared /etc/cloudflared || true
  chmod 0750 /etc/cloudflared || true
fi

systemctl daemon-reload
if systemctl is-active --quiet cloudflared.service 2>/dev/null; then
  systemctl try-restart cloudflared.service || true
  echo "cloudflared picked up new user/exclusions: $(systemctl is-active cloudflared.service)"
fi

echo "Rendering real config (Proton WG + native WARP MASQUE) ..."
if ! OUT=/etc/mihomo/config.yaml MIHOMO_BIN=/usr/local/bin/mihomo bash "$SCRIPT_DIR/render-mihomo-config.sh"; then
  cat >&2 <<'RENDER_FAIL'
ERROR: render step failed; unit was NOT installed and routing was NOT enabled.
Fix the cause above, then re-run: sudo bash mihomo/install-service.sh
Nothing in the kernel tunnels was touched.
RENDER_FAIL
  exit 1
fi

/usr/local/bin/mihomo -t -d /etc/mihomo -f /etc/mihomo/config.yaml >/dev/null 2>&1 \
  && echo "Config test: OK" \
  || { echo "ERROR: rendered config failed mihomo -t; aborting install." >&2; exit 1; }

# IPv6 forwarding for exit-node transit (ADR-015): peer v6 traffic arrives on
# tailscale0 and the kernel must forward it into mihomo0. Persist via a
# sysctl.d sidecar and apply now (idempotent; Tailscale requires the same).
install -m 0644 "$SCRIPT_DIR/ipv6-forwarding.conf" /etc/sysctl.d/90-mihomo-ipv6-forwarding.conf
sysctl -q -p /etc/sysctl.d/90-mihomo-ipv6-forwarding.conf
echo "IPv6 forwarding: net.ipv6.conf.all.forwarding=$(sysctl -n net.ipv6.conf.all.forwarding)"

install -m 0644 "$SCRIPT_DIR/mihomo.service" /etc/systemd/system/mihomo.service
systemctl daemon-reload
echo "Unit installed: /etc/systemd/system/mihomo.service"

# Retire legacy usque-warp-socks.service now that new config passed mihomo -t (ADR-010).
if [ -f /etc/systemd/system/usque-warp-socks.service ] || [ -e /usr/local/bin/usque ] || [ -e /usr/local/bin/.usque-pr-sha ]; then
  systemctl disable --now usque-warp-socks.service >/dev/null 2>&1 || true
  rm -f /etc/systemd/system/usque-warp-socks.service /usr/local/bin/usque /usr/local/bin/.usque-pr-sha
  systemctl daemon-reload
  echo "Retired legacy usque-warp-socks.service and /usr/local/bin/usque"
fi

if [ "$(systemctl is-active mihomo.service 2>/dev/null)" = "active" ]; then
  systemctl restart mihomo.service
  sleep 2
  echo "mihomo.service was running: restarted. active=$(systemctl is-active mihomo.service)"
  # Delete the retired US provider cache only after the replacement config and
  # unit are active, so a failed install or restart cannot strand the old daemon.
  systemctl is-active --quiet mihomo
  rm -f /etc/mihomo/providers/free-us.yaml
  ip -o link show mihomo0 >/dev/null 2>&1 && echo "TUN mihomo0 present" || echo "WARN: mihomo0 absent (journalctl -u mihomo -n 50)"
elif [ "${ENABLE_MIHOMO:-0}" = "1" ]; then
  systemctl enable --now mihomo.service
  # Delete the retired US provider cache only after the unit starts cleanly.
  systemctl is-active --quiet mihomo
  rm -f /etc/mihomo/providers/free-us.yaml
  echo "mihomo.service enabled and started."
else
  cat <<'NEXT_STEPS'
Validate-only install complete. Routing is NOT enabled yet.
Before enabling:
  1. Open a NEW SSH session alongside the current one (lockout safety).
  2. Verify current session still works after step 1.
Then enable:
  sudo systemctl enable --now mihomo.service
  bash mihomo/probe-mihomo.sh
Rollback at any time:
  sudo systemctl disable --now mihomo.service
NEXT_STEPS
  # Service is inactive and not started; confirm no active daemon before cleanup.
  if ! systemctl is-active --quiet mihomo; then
    rm -f /etc/mihomo/providers/free-us.yaml
  fi
fi
