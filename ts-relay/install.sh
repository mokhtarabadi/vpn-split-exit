#!/usr/bin/env bash
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
# Root install for ts-sni-relay (unprivileged systemd service on :443).
# Reply-path routing for :443 is owned by Mihomo (SRC-PORT,443,via-physical);
# this script never installs iptables mangle marks or policy tables.
# Run as root: sudo bash ts-relay/install.sh
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "ERROR: must run as root" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Create dedicated unprivileged service user idempotently (CAP_NET_BIND_SERVICE binds :443).
if ! id -u ts-relay >/dev/null 2>&1; then
  useradd --system --no-create-home --shell /usr/sbin/nologin ts-relay
  echo "Created system user: ts-relay"
fi

# Remove retired net-hook script if present from older installs (ADR-003).
rm -f /usr/local/bin/ts-relay-net.sh

install -m 0755 "$SCRIPT_DIR/ts-sni-relay.py" /usr/local/bin/ts-sni-relay.py
install -m 0644 "$SCRIPT_DIR/ts-sni-relay.service" /etc/systemd/system/ts-sni-relay.service

# Ensure inbound 443/tcp is allowed when UFW is installed.
if command -v ufw >/dev/null 2>&1; then
  ufw allow 443/tcp >/dev/null || true
fi

systemctl daemon-reload
systemctl enable --now ts-sni-relay.service
systemctl restart ts-sni-relay.service
sleep 2

systemctl is-active --quiet ts-sni-relay.service || { echo "ERROR: ts-sni-relay.service not active" >&2; exit 1; }
ss -tln | grep -qE ':443\s' || { echo "ERROR: nothing listening on :443" >&2; exit 1; }

echo "--- self-test via relay (allow controlplane.tailscale.com) ---"
RELAY_OUT="$(curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 'https://controlplane.tailscale.com:443/key?v=130' || true)"
printf '%s\n' "$RELAY_OUT" | grep -q 'mkey' || { echo "ERROR: relay self-test failed (no mkey via 127.0.0.1:443)" >&2; exit 1; }

echo "--- self-test via relay (drop disallowed SNI example.com) ---"
if curl -m 5 -sk --resolve example.com:443:127.0.0.1 'https://example.com:443/' >/dev/null 2>&1; then
  echo "ERROR: relay accepted disallowed SNI example.com" >&2
  exit 1
fi

echo "install OK (user=$(ps -eo user:20=,args= | awk '/ts-sni-relay\.py/{print $1; exit}'))"
