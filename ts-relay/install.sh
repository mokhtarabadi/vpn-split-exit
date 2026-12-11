#!/usr/bin/env bash
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
# install.sh — global install for ts-sni-relay (ONE systemd service total).
# Run as root:  sudo ./install.sh
# Env overrides: IFACE (default ens3), GW (auto-detected).
set -euo pipefail
cd "$(dirname "$0")"

install -m 755 ts-sni-relay.py /usr/local/bin/ts-sni-relay.py
install -m 755 ts-relay-net.sh  /usr/local/bin/ts-relay-net.sh
install -m 644 ts-sni-relay.service /etc/systemd/system/ts-sni-relay.service

# Drop the legacy multiport (22,443) rule from the earlier experiment — SSH now
# lives in ~/vpn (usque/ssh-link.sh, mark 0x2/table 101). Then (re)install the
# 443-only rule via ts-relay-net.sh.
/usr/local/bin/ts-relay-net.sh
iptables -t mangle -D OUTPUT -p tcp -m multiport --sports 22,443 -j MARK --set-mark 0x1 2>/dev/null || true
/usr/local/bin/ts-relay-net.sh
sleep 1
systemctl daemon-reload
systemctl enable --now ts-sni-relay
sleep 2
systemctl status ts-sni-relay --no-pager | head -12 || true
ss -tlnp | grep ':443' || { echo 'NOT LISTENING on 443'; exit 1; }
echo '--- self-test via relay ---'
RELAY_OUT="$(curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 'https://controlplane.tailscale.com:443/key?v=130' || true)"
echo "$RELAY_OUT" | head -4 || true
echo "$RELAY_OUT" | grep -q 'mkey' || { echo 'relay self-test: FAIL no mkey via 127.0.0.1:443' >&2; exit 1; }
echo 'install OK'
