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

install -d -m 0700 /etc/mihomo /etc/mihomo/rules

# WARP egress adapter: Cloudflare's WireGuard endpoint (UDP 2408) is blocked
# from this host, so WARP rides MASQUE (443/QUIC) exposed as a local SOCKS5
# proxy; Mihomo still owns every routing decision. See DECISIONS ADR-007/009.
# UDP: released usque builds reject standard SOCKS5 UDP ASSOCIATE clients
# (upstream issue #105, association keyed by ip:port); PR #107 fixes the bind
# check, so the adapter is built from that pinned commit. The release binary
# remains only as a build-failure fallback (TCP fine, UDP ASSOCIATE broken).
USQUE_PR_SHA="79e3848a0060a054abbdccf24ea12f18524bb616"
USQUE_STAMP="/usr/local/bin/.usque-pr-sha"
GO_TARBALL="go1.27.5.linux-amd64.tar.gz"
GO_SHA256="174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91"
USQUE_SHA="4117e20695078af9c11edecd1a826c009bbc7ea0b7f64458612b4198910bc313"
USQUE_ASSET="usque_4.2.1_linux_amd64.zip"
USQUE_URL="https://github.com/Diniboy1123/usque/releases/download/v4.2.1/${USQUE_ASSET}"

install_usque_fallback() {
  UZ="$TMP_DIR/$USQUE_ASSET"
  command -v unzip >/dev/null 2>&1 || { echo "ERROR: unzip not installed; cannot extract $USQUE_ASSET" >&2; return 1; }
  echo "Installing WARP MASQUE adapter (release fallback, $USQUE_ASSET) ..."
  if [ -f "$REPO_ROOT/staging/$USQUE_ASSET" ]; then
    cp "$REPO_ROOT/staging/$USQUE_ASSET" "$UZ"
  else
    curl -fsSL -m 300 -o "$UZ" "$USQUE_URL"
  fi
  printf '%s  %s\n' "$USQUE_SHA" "$UZ" | sha256sum -c -
  unzip -o -q "$UZ" usque -d "$TMP_DIR"
  install -m 0755 "$TMP_DIR/usque" /usr/local/bin/usque
  rm -f "$USQUE_STAMP"
  echo "Installed /usr/local/bin/usque (release fallback)"
}

# Build the WARP MASQUE adapter from pinned commit $USQUE_PR_SHA (upstream PR #107).
# Why direct SHA / PR-ref fetch instead of --branch: branch names disappear after
# PR merge or cleanup, which would silently force a fallback to the release binary.
# Edge case: verify checked-out HEAD matches $USQUE_PR_SHA before running go build.
# Assumptions: curl and git exist on PATH; Go archive integrity is verified by $GO_SHA256.
build_usque_pr() {
  echo "Building WARP adapter from usque PR #107 @ $USQUE_PR_SHA ..."
  command -v git >/dev/null 2>&1 || { echo "WARN: git not installed; cannot build PR107" >&2; return 1; }
  curl -fsSL -m 600 -o "$TMP_DIR/$GO_TARBALL" "https://go.dev/dl/$GO_TARBALL" || return 1
  printf '%s  %s\n' "$GO_SHA256" "$TMP_DIR/$GO_TARBALL" | sha256sum -c - >/dev/null || return 1
  tar -xzf "$TMP_DIR/$GO_TARBALL" -C "$TMP_DIR" || return 1
  mkdir -p "$TMP_DIR/usque-src"
  git -C "$TMP_DIR/usque-src" init --quiet || return 1
  git -C "$TMP_DIR/usque-src" remote add origin https://github.com/Diniboy1123/usque.git || return 1
  # Fetch the exact commit directly first; fall back to the immutable GitHub PR ref if direct SHA fetch is rejected.
  if ! git -C "$TMP_DIR/usque-src" fetch --quiet --depth 1 origin "$USQUE_PR_SHA"; then
    git -C "$TMP_DIR/usque-src" fetch --quiet --depth 1 origin refs/pull/107/head || return 1
  fi
  git -C "$TMP_DIR/usque-src" checkout --quiet FETCH_HEAD || return 1
  # Hard supply-chain gate: abort build if checked-out HEAD does not match the pinned SHA.
  [ "$(git -C "$TMP_DIR/usque-src" rev-parse HEAD)" = "$USQUE_PR_SHA" ] || return 1
  (cd "$TMP_DIR/usque-src" && env PATH="$TMP_DIR/go/bin:$PATH" GOPATH="$TMP_DIR/gopath" GOCACHE="$TMP_DIR/gocache" GOTOOLCHAIN=local CGO_ENABLED=0 go build -o "$TMP_DIR/usque" .) || return 1
  install -m 0755 "$TMP_DIR/usque" /usr/local/bin/usque || return 1
  printf '%s\n' "$USQUE_PR_SHA" > "$USQUE_STAMP"
  echo "Installed PR107-built /usr/local/bin/usque"
}

if [ "$(cat "$USQUE_STAMP" 2>/dev/null || true)" = "$USQUE_PR_SHA" ] && [ -x /usr/local/bin/usque ]; then
  echo "WARP MASQUE adapter (PR107 @$USQUE_PR_SHA) already installed"
elif build_usque_pr; then
  :
else
  echo "WARN: PR107 source build failed; falling back to release binary (UDP ASSOCIATE limitation applies)" >&2
  install_usque_fallback
fi
[ -r /etc/usque/config.json ] || {
  echo "ERROR: /etc/usque/config.json missing (WARP account data). Run: sudo usque refresh/register" >&2
  exit 1
}
# Service users must exist before any chown below (fresh-host safe).
for _su in usque cloudflared; do
  if ! id -u "$_su" >/dev/null 2>&1; then
    useradd --system --no-create-home --shell /usr/sbin/nologin "$_su"
    echo "Created system user: $_su"
  fi
done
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

# The adapter runs unprivileged: it needs to traverse the directory and read
# the account file, and nothing more.
install -d -m 0750 -o root -g usque /etc/usque
chown root:usque /etc/usque/config.json
chmod 0640 /etc/usque/config.json
install -m 0644 "$SCRIPT_DIR/usque-warp-socks.service" /etc/systemd/system/usque-warp-socks.service
systemctl daemon-reload
systemctl enable --now usque-warp-socks.service
systemctl try-restart usque-warp-socks.service || true
sleep 1
echo "WARP adapter: $(systemctl is-active usque-warp-socks.service)"
if systemctl is-active --quiet cloudflared.service 2>/dev/null; then
  systemctl try-restart cloudflared.service || true
  echo "cloudflared picked up new user/exclusions: $(systemctl is-active cloudflared.service)"
fi

echo "Rendering real config (Proton conf from renderer defaults; WARP via local SOCKS5 adapter) ..."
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

install -m 0644 "$SCRIPT_DIR/mihomo.service" /etc/systemd/system/mihomo.service
systemctl daemon-reload
echo "Unit installed: /etc/systemd/system/mihomo.service"

if [ "$(systemctl is-active mihomo.service 2>/dev/null)" = "active" ]; then
  systemctl restart mihomo.service
  sleep 2
  echo "mihomo.service was running: restarted. active=$(systemctl is-active mihomo.service)"
  ip -o link show mihomo0 >/dev/null 2>&1 && echo "TUN mihomo0 present" || echo "WARN: mihomo0 absent (journalctl -u mihomo -n 50)"
elif [ "${ENABLE_MIHOMO:-0}" = "1" ]; then
  systemctl enable --now mihomo.service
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
fi
