#!/usr/bin/env bash
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
# ts-relay-net.sh — ensure firewall + reply-path routing for ts-sni-relay.
# Idempotent: safe to run on every boot / service start.
# Env overrides: IFACE (default ens3), GW (auto-detected from main table).
set -euo pipefail

IFACE="${IFACE:-ens3}"
TABLE=100
MARK="0x1"

GW="${GW:-$(ip route show table main | awk -v dev="$IFACE" '$0 ~ "via .* dev " dev {print $3; exit}')}"
if [ -z "${GW:-}" ]; then
  echo "ts-relay-net: ERROR: no gateway found on $IFACE" >&2
  exit 1
fi

# Replies to inbound :443 (relay) must leave via $IFACE (default route points
# elsewhere, e.g. a VPN/WARP tunnel). Only packets with our MARK use this
# table, so all other server traffic is untouched. NOTE: SSH (:22) is NOT
# handled here by design — it lives in ~/vpn (usque/ssh-link.sh, table 101).
# This slice covers ONLY: control-plane relay + mihomo + xray.
ip route replace default via "$GW" dev "$IFACE" table $TABLE
ip rule add priority 1000 fwmark $MARK lookup $TABLE 2>/dev/null || true
ip rule show | grep -q "fwmark 0x1 lookup 100" || { echo "ts-relay-net: ERROR: rule 1000 missing" >&2; exit 1; }
iptables -t mangle -C OUTPUT -p tcp --sport 443 -j MARK --set-mark $MARK 2>/dev/null \
	|| iptables -t mangle -I OUTPUT -p tcp --sport 443 -j MARK --set-mark $MARK

# Open inbound 443 (ufw if present, else raw iptables).
if command -v ufw >/dev/null 2>&1; then
  ufw allow 443/tcp >/dev/null 2>&1 || true
else
  iptables -C INPUT -p tcp --dport 443 -j ACCEPT 2>/dev/null \
    || iptables -I INPUT -p tcp --dport 443 -j ACCEPT
fi

echo "ts-relay-net: OK gw=$GW dev=$IFACE"
