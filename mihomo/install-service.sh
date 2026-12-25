#!/usr/bin/env bash
# Sibling Docs: mihomo/README.md | Decisions: mihomo/DECISIONS.md
# Root install: pinned Mihomo binary (checksum-verified) + rendered config +
# systemd unit. Validate-only by default; ENABLE_MIHOMO=1 also enables/starts.
# Must run as root (sudo bash mihomo/install-service.sh from repo root).
set -euo pipefail

# Validate routing preset early (ADR-019) before any host checks or root render.
PRESET="${PRESET:-full}"
case "$PRESET" in
  full|proton|warp|split) ;;
  *) echo "ERROR: PRESET must be one of full, proton, warp, split (got '$PRESET')" >&2; exit 1 ;;
esac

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

PROTON_CONF="${PROTON_CONF:-/etc/wireguard/proton.conf}"
USQUE_CONF="${USQUE_CONF:-/etc/usque/config.json}"
# Verify only the secret files required by the selected preset (ADR-019) so
# proton-only or warp-only installs do not depend on unused upstream credentials.
case "$PRESET" in
  full|proton|split)
    [ -r "$PROTON_CONF" ] || {
      echo "ERROR: $PROTON_CONF missing (Proton WireGuard account data required for PRESET=$PRESET)." >&2
      exit 1
    }
    ;;
esac
case "$PRESET" in
  full|warp|split)
    [ -r "$USQUE_CONF" ] || {
      echo "ERROR: $USQUE_CONF missing (WARP MASQUE account data required for PRESET=$PRESET)." >&2
      exit 1
    }
    ;;
esac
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

echo "Rendering real config (preset=$PRESET) ..."
if ! PRESET="$PRESET" OUT=/etc/mihomo/config.yaml MIHOMO_BIN=/usr/local/bin/mihomo bash "$SCRIPT_DIR/render-mihomo-config.sh"; then
  cat >&2 <<RENDER_FAIL
ERROR: render step failed; unit was NOT installed and routing was NOT enabled.
Fix the cause above, then re-run: sudo PRESET=$PRESET bash mihomo/install-service.sh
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

# Install ADR-022 Tailscale exit-node DNS lifecycle hook (validate-only safe:
# the hook runs only when mihomo.service starts, restarts, or stops).
install -d -m 0755 /usr/local/libexec
install -m 0755 "$SCRIPT_DIR/tailscale-dns-hook.sh" /usr/local/libexec/mihomo-tailscale-dns.sh
echo "Hook installed: /usr/local/libexec/mihomo-tailscale-dns.sh"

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
  echo "Verify with: PRESET=$PRESET bash mihomo/probe-mihomo.sh"
elif [ "${ENABLE_MIHOMO:-0}" = "1" ]; then
  systemctl enable --now mihomo.service
  # Delete the retired US provider cache only after the unit starts cleanly.
  systemctl is-active --quiet mihomo
  rm -f /etc/mihomo/providers/free-us.yaml
  echo "mihomo.service enabled and started."
  echo "Verify with: PRESET=$PRESET bash mihomo/probe-mihomo.sh"
else
  cat <<'NEXT_STEPS'
Validate-only install complete. Routing is NOT enabled yet.
Before enabling:
  1. Open a NEW SSH session alongside the current one (lockout safety).
  2. Verify current session still works after step 1.
Then enable:
  sudo systemctl enable --now mihomo.service
NEXT_STEPS
  # Keep the heredoc single-quoted so the rest of NEXT_STEPS stays literal,
  # then print the matching probe command with the active PRESET expanded.
  printf '  PRESET=%s bash mihomo/probe-mihomo.sh\n' "$PRESET"
  cat <<'NEXT_STEPS'
Rollback at any time:
  sudo systemctl disable --now mihomo.service
NEXT_STEPS
  # Service is inactive and not started; confirm no active daemon before cleanup.
  if ! systemctl is-active --quiet mihomo; then
    rm -f /etc/mihomo/providers/free-us.yaml
  fi
fi
