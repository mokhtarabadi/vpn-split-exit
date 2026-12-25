#!/usr/bin/env bash
# Sibling Docs: mihomo/README.md | Decisions: mihomo/DECISIONS.md
# Generates the full-switch Mihomo config (Proton as a native WireGuard
# outbound, WARP as a native Mihomo MASQUE outbound; real keys only in the
# root-owned render). DRY_RUN=1 prints masked config.
set -euo pipefail

_on_err() {
  local rc=$?
  echo "ERROR: render-mihomo-config.sh failed at line $1 (exit $rc)" >&2
}
trap '_on_err $LINENO' ERR

OUT="${OUT:-/etc/mihomo/config.yaml}"
DRY_RUN="${DRY_RUN:-0}"
PHYS_IFACE="${PHYS_IFACE:-ens3}"
TS_IFACE="${TS_IFACE:-tailscale0}"
STAGING_UID="${STAGING_UID:-}"
TUN_STACK="${TUN_STACK:-mips}"
AUTO_REDIRECT="${AUTO_REDIRECT:-false}"
STRICT_ROUTE="${STRICT_ROUTE:-false}"
PROTON_CONF="${PROTON_CONF:-/etc/wireguard/proton.conf}"
USQUE_CONF="${USQUE_CONF:-/etc/usque/config.json}"
# Optional third exit (ADR-014): Netherlands clash subscription for the porn
# category + BitTorrent signals. No type filter: every proxy in that file is
# eligible. FREE_NL_ENABLED=0 drops every free-nl block.
FREE_NL_ENABLED="${FREE_NL_ENABLED:-1}"
FREE_NL_URL="${FREE_NL_URL:-https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/country/NL/clash-0001.yaml}"
case "$FREE_NL_ENABLED" in
  0|1) ;;
  *) echo "ERROR: FREE_NL_ENABLED must be 0 or 1 (got '$FREE_NL_ENABLED')" >&2; exit 1 ;;
esac
# Reject retired US env gates (ADR-014) so callers cannot silently fail open
# to the Netherlands free exit when trying to disable or override the old exit.
if [ "${FREE_US_ENABLED+x}" = "x" ] || [ "${FREE_US_URL+x}" = "x" ]; then
  echo "ERROR: FREE_US_ENABLED and FREE_US_URL were replaced by FREE_NL_ENABLED and FREE_NL_URL (ADR-014)" >&2
  exit 1
fi
# Validate FREE_NL_URL before unquoted YAML interpolation to block scheme errors
# and YAML key/comment injection (including newlines caught by [[:space:]]).
case "$FREE_NL_URL" in
  http://*|https://*) ;;
  *) echo "ERROR: FREE_NL_URL must start with http:// or https:// (got '$FREE_NL_URL')" >&2; exit 1 ;;
esac
case "$FREE_NL_URL" in
  *[[:space:]\"\'#\\]*)
    echo "ERROR: FREE_NL_URL must not contain whitespace, quotes, '#', or backslashes" >&2
    exit 1
    ;;
esac
# Server-side ad blocking (ADR-018): MetaCubeX/meta-rules-dat binary .mrs
# domain rule-set rejected after physical/Tailscale/private guards and before
# AI/Google/Spotify rules. ADS_BLOCK_ENABLED=0 drops both provider and rule.
ADS_BLOCK_ENABLED="${ADS_BLOCK_ENABLED:-1}"
case "$ADS_BLOCK_ENABLED" in
  0|1) ;;
  *) echo "ERROR: ADS_BLOCK_ENABLED must be 0 or 1 (got '$ADS_BLOCK_ENABLED')" >&2; exit 1 ;;
esac
DUMMY_KEY="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
P_PRIV="$DUMMY_KEY"
P_PUB="$DUMMY_KEY"
P_IP4="10.2.0.2/32"
P_IP6="2a07:b944::2:2/128"
P_SERVER="146.70.230.130"
P_PORT="51820"
P_MTU="1420"
W_PRIV="$DUMMY_KEY"
W_PUB="$DUMMY_KEY"
W_IP4="172.16.0.2"
W_IP6="2606:4700:110::2"
W_SERVER="162.159.198.1"
W_PORT="443"
W_MTU="1280"

parse_proton() {
  [ -r "$PROTON_CONF" ] || return 0
  local _v _addr _ep _a4 _a6
  _v="$(sed -n 's/^PrivateKey[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | tr -d ' \r')"
  if [ -n "$_v" ]; then P_PRIV="$_v"; fi
  _addr="$(sed -n 's/^Address[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | tr -d ' \r')"
  if [ -n "$_addr" ]; then
    _a4="$(printf '%s' "$_addr" | tr ',' '\n' | grep '\.' | head -1 || true)"
    _a6="$(printf '%s' "$_addr" | tr ',' '\n' | grep ':' | head -1 || true)"
    if [ -n "$_a4" ]; then P_IP4="$_a4"; fi
    if [ -n "$_a6" ]; then P_IP6="$_a6"; fi
  fi
  _ep="$(sed -n 's/^Endpoint[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | tr -d ' \r')"
  if [ -n "$_ep" ]; then
    P_PORT="${_ep##*:}"
    P_SERVER="${_ep%:*}"
    P_SERVER="${P_SERVER#\[}"
    P_SERVER="${P_SERVER%\]}"
  fi
  _v="$(sed -n 's/^PublicKey[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | tr -d ' \r')"
  if [ -n "$_v" ]; then P_PUB="$_v"; fi
  _v="$(sed -n 's/^MTU[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | tr -d ' \r')"
  if [ -n "$_v" ]; then P_MTU="$_v"; fi
}

# Parse WARP MASQUE credentials from root-owned /etc/usque/config.json.
# Strips PEM headers from endpoint_pub_key/private_key to raw base64 DER
# required by Mihomo's native type: masque outbound (ADR-010).
parse_warp_masque() {
  [ -r "$USQUE_CONF" ] || return 0
  local _out
  _out="$(USQUE_CONF="$USQUE_CONF" python3 - <<'PY'
import json, os, shlex
with open(os.environ["USQUE_CONF"]) as f:
    c = json.load(f)
def strip_pem(v):
    return "".join(ln.strip() for ln in (v or "").strip().splitlines() if not ln.strip().startswith("-----"))
vals = {
    "W_PRIV": strip_pem(c.get("private_key", "")),
    "W_PUB": strip_pem(c.get("endpoint_pub_key", "")),
    "W_IP4": (c.get("ipv4") or "").strip(),
    "W_IP6": (c.get("ipv6") or "").strip(),
    "W_SERVER": (c.get("endpoint_v4") or "").strip(),
}
for k, v in vals.items():
    if v:
        print(f"{k}={shlex.quote(v)}")
PY
)"
  eval "$_out"
}

for ifc in "$PHYS_IFACE" "$TS_IFACE"; do
  ip link show dev "$ifc" >/dev/null 2>&1 || { echo "ERROR: interface not found: $ifc" >&2; exit 1; }
done

ADDR_PLEN="$(ip -o -4 addr show dev "$PHYS_IFACE" | awk '{print $4}' | head -1)"
[ -n "$ADDR_PLEN" ] || { echo "ERROR: no IPv4 address on $PHYS_IFACE" >&2; exit 1; }
ENS3_SUBNET="$(ADDR_PLEN="$ADDR_PLEN" python3 -c 'import ipaddress, os; print(ipaddress.ip_network(os.environ["ADDR_PLEN"], strict=False))')"
[ -n "$ENS3_SUBNET" ] || { echo "ERROR: could not derive subnet from $ADDR_PLEN" >&2; exit 1; }

# Docker bridge networks must bypass the TUN (host->container traffic).
DOCKER_NETS="$(ip -o route show | grep -E 'dev (docker0|br-)' | awk '{print $1}' | sort -u || true)"
ROUTE_EXCLUDE_ITEMS="    - $ENS3_SUBNET"
if [ -n "$DOCKER_NETS" ]; then
  while IFS= read -r net; do
    if [ -n "$net" ]; then ROUTE_EXCLUDE_ITEMS="${ROUTE_EXCLUDE_ITEMS}
    - $net"; fi
  done <<< "$DOCKER_NETS"
fi

# Docker bridges are named here for include-interface below (ADR-008):
# ingress from lo + bridges is routed into the TUN, so container traffic
# itself transits Mihomo. auto-redirect must stay off for that path:
# redirected transit flows are dropped by the tun listener (empirically
# verified 2026-12-12), while routed transit flows are handled.
DOCKER_IFACES="$(ip -o link show | awk '{print $2}' | tr -d ':' | grep -E '^(docker0|br-)' | sort -u || true)"
DOCKER_IFACE_SUFFIX=""
if [ -n "$DOCKER_IFACES" ]; then
  while IFS= read -r _iface; do
    if [ -n "$_iface" ]; then
      DOCKER_IFACE_SUFFIX="$DOCKER_IFACE_SUFFIX, $_iface"
    fi
  done <<< "$DOCKER_IFACES"
fi

emit_config() {
  local staging_tun_line=""
  if [ -n "$STAGING_UID" ]; then
    staging_tun_line="  include-uid: [$STAGING_UID]"
  fi
  # Daemon UIDs whose own upstream dials must never be captured:
  # cloudflared (QUIC to edge). See ADR-008/010.
  local exclude_uid_line=""
  _exclude_uids=""
  for _u in cloudflared; do
    _uid="$(id -u "$_u" 2>/dev/null || true)"
    if [ -n "$_uid" ]; then
      if [ -z "$_exclude_uids" ]; then
        _exclude_uids="$_uid"
      else
        _exclude_uids="$_exclude_uids, $_uid"
      fi
    fi
  done
  if [ -n "$_exclude_uids" ]; then
    exclude_uid_line="  exclude-uid: [$_exclude_uids]"
  fi
  local include_tun_line="  include-interface: [lo, $TS_IFACE$DOCKER_IFACE_SUFFIX]"
  parse_proton
  parse_warp_masque
  if [ "$DRY_RUN" != "1" ] && [ "$P_PRIV" = "$DUMMY_KEY" ]; then
    echo "ERROR: Proton private key not readable from $PROTON_CONF (real render requires it; dummy fallback is preview-only)" >&2
    exit 1
  fi
  if [ "$DRY_RUN" != "1" ] && { [ "$W_PRIV" = "$DUMMY_KEY" ] || [ "$W_PUB" = "$DUMMY_KEY" ]; }; then
    echo "ERROR: WARP MASQUE keys not readable from $USQUE_CONF (real render requires them; dummy fallback is preview-only)" >&2
    exit 1
  fi
  # ADR-014 optional free-NL exit: provider + url-test group, porn rule
  # provider, and torrent-signal rules. Empty when FREE_NL_ENABLED=0 so the
  # heredoc below expands to the pre-existing shape. No filter: ss, vless,
  # vmess, trojan, and hysteria2 in the clash file all stay eligible.
  local free_nl_block="" free_nl_porn_block="" free_nl_rules_block=""
  if [ "$FREE_NL_ENABLED" = "1" ]; then
    free_nl_block="$(cat <<FREE_NL_EOF
proxy-providers:
  free-nl:
    type: http
    path: ./providers/free-nl.yaml
    url: $FREE_NL_URL
    interval: 86400
    proxy: DIRECT
    override:
      skip-cert-verify: false
      ip-version: dual
    health-check:
      enable: true
      url: https://www.gstatic.com/generate_204
      interval: 300
      timeout: 5000
      lazy: true

proxy-groups:
  - name: via-free-nl
    type: url-test
    use: [free-nl]
    url: https://www.gstatic.com/generate_204
    interval: 300
    tolerance: 50
    lazy: true
FREE_NL_EOF
)"
    free_nl_porn_block="$(cat <<FREE_PORN_EOF
  category-porn:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/category-porn.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-porn.mrs
FREE_PORN_EOF
)"
    free_nl_rules_block='  - RULE-SET,category-porn,via-free-nl
  - DOMAIN-SUFFIX,onlyfans.com,via-free-nl
  - DOMAIN-SUFFIX,fansly.com,via-free-nl
  - DOMAIN-SUFFIX,fux.com,via-free-nl
  - DOMAIN-KEYWORD,torrent,via-free-nl
  - DST-PORT,6881-6889,via-free-nl'
  fi
  # ADR-018 server-side ad blocking: MetaCubeX category-ads-all.mrs domain
  # rule-provider and REJECT rule. Empty when ADS_BLOCK_ENABLED=0 so operators
  # have instant single-command rollback without modifying tracked scripts.
  local ads_provider_block="" ads_rules_block=""
  if [ "$ADS_BLOCK_ENABLED" = "1" ]; then
    ads_provider_block="$(cat <<'ADS_PROV_EOF'
  category-ads-all:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/category-ads-all.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-ads-all.mrs
ADS_PROV_EOF
)"
    ads_rules_block='  - RULE-SET,category-ads-all,REJECT'
  fi
cat <<YAML_EOF
# Generated by render-mihomo-config.sh — full-switch (secrets only in root-owned real render; DRY_RUN masked).
mode: rule
log-level: info
ipv6: true
allow-lan: false
external-controller: 127.0.0.1:9090
profile:
  store-selected: true

tun:
  enable: true
  stack: $TUN_STACK
  device: mihomo0
  auto-route: true
  auto-redirect: $AUTO_REDIRECT
  auto-detect-interface: true
  strict-route: $STRICT_ROUTE
  inet6-address: [fdfe:dcba:9876::1/126]
  dns-hijack: [any:53, tcp://any:53]
YAML_EOF
  if [ -n "$staging_tun_line" ]; then
    printf '%s\n' "$staging_tun_line"
  fi
  if [ -n "$exclude_uid_line" ]; then
    printf '%s\n' "$exclude_uid_line"
  fi
  printf '%s\n' "$include_tun_line"
cat <<YAML_EOF
  route-exclude-address:
$ROUTE_EXCLUDE_ITEMS

sniffer:
  enable: true
  force-dns-mapping: true
  parse-pure-ip: true
  override-destination: false
  sniff:
    TLS:
      ports: [443, 8443]
      override-destination: true
    QUIC:
      ports: [443, 8443]
      override-destination: true
    HTTP:
      ports: [80, 8080, 8880]
      override-destination: true

dns:
  enable: true
  ipv6: true
  ipv6-timeout: 300
  cache-algorithm: arc
  enhanced-mode: redir-host
  default-nameserver: [1.1.1.1, 1.0.0.1]
  nameserver-policy:
    '+.ts.net': '100.100.100.100'
  nameserver:
    - https://1.1.1.1/dns-query
    - https://1.0.0.1/dns-query
  direct-nameserver: [1.1.1.1, 1.0.0.1]
  direct-nameserver-follow-policy: false
  proxy-server-nameserver: [1.1.1.1, 1.0.0.1]
  disable-qtype-65: true

proxies:
  - name: via-proton
    type: wireguard
    interface-name: $PHYS_IFACE
    private-key: $P_PRIV
    ip: $P_IP4
    ipv6: $P_IP6
    udp: true
    ip-version: dual   # both families stay eligible; the first successful dial wins
    mtu: $P_MTU
    persistent-keepalive: 25
    peers:
      - server: $P_SERVER
        port: $P_PORT
        public-key: $P_PUB
        allowed-ips: ['0.0.0.0/0', '::/0']
  - name: via-warp
    type: masque
    interface-name: $PHYS_IFACE
    server: $W_SERVER
    port: $W_PORT
    private-key: $W_PRIV
    public-key: $W_PUB
    ip: $W_IP4
    ipv6: $W_IP6
    mtu: $W_MTU
    udp: true
    ip-version: dual
  - {name: via-physical, type: direct, interface-name: $PHYS_IFACE, ip-version: dual}
  - {name: via-tailscale, type: direct, interface-name: $TS_IFACE, ip-version: dual}
$free_nl_block
rule-providers:
  openai:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/openai.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/openai.mrs
  anthropic:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/anthropic.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/anthropic.mrs
  google:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/google.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/google.mrs
  spotify:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/spotify.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/spotify.mrs
$ads_provider_block
$free_nl_porn_block
rules:
  - SRC-PORT,22,via-physical
  - DOMAIN-SUFFIX,ts.net,via-tailscale
  - IP-CIDR,100.64.0.0/10,via-tailscale,no-resolve
  - IP-CIDR6,fd7a:115c:a1e0::/48,via-tailscale,no-resolve  # Tailscale v6 ULA, same guard as 100.64.0.0/10
  - SRC-PORT,443,via-physical
  - IP-CIDR,127.0.0.0/8,via-physical,no-resolve
  - IP-CIDR,10.0.0.0/8,via-physical,no-resolve
  - IP-CIDR,192.168.0.0/16,via-physical,no-resolve
  - IP-CIDR6,::1/128,via-physical,no-resolve
  - IP-CIDR6,fe80::/10,via-physical,no-resolve
  - IP-CIDR6,fc00::/7,via-physical,no-resolve          # after the Tailscale /48 above
$ads_rules_block
  - DOMAIN-SUFFIX,openai.com,via-proton
  - DOMAIN-SUFFIX,chatgpt.com,via-proton
  - DOMAIN-SUFFIX,anthropic.com,via-proton
  - DOMAIN-SUFFIX,claude.ai,via-proton
  - DOMAIN-SUFFIX,gemini.google.com,via-proton
  - DOMAIN-SUFFIX,googleapis.com,via-proton
  - DOMAIN-SUFFIX,spotify.com,via-proton
  - DOMAIN-SUFFIX,scdn.co,via-proton
  - RULE-SET,openai,via-proton
  - RULE-SET,anthropic,via-proton
  - RULE-SET,google,via-proton
  - RULE-SET,spotify,via-proton
  - GEOIP,google,via-proton,no-resolve
$free_nl_rules_block
  - MATCH,via-warp
YAML_EOF
}

if [ "$DRY_RUN" = "1" ]; then
  emit_config | sed -E 's/(private-key:[[:space:]]*).*/\1REDACTED/; s/(pre-shared-key:[[:space:]]*).*/\1REDACTED/; s/(reserved:[[:space:]]*).*/\1REDACTED/; s/(public-key:[[:space:]]*).*/\1REDACTED/'
  exit 0
fi

OUT_DIR="$(dirname "$OUT")"
mkdir -p "$OUT_DIR"
TMP_FILE="$(mktemp "$OUT_DIR/.config.yaml.XXXXXX")"
trap 'rm -f "$TMP_FILE"' EXIT
emit_config > "$TMP_FILE"
chmod 600 "$TMP_FILE"
mv "$TMP_FILE" "$OUT"
trap - EXIT
echo "Rendered $OUT (physical subnet: $ENS3_SUBNET)"

BIN="${MIHOMO_BIN:-}"
if [ -z "$BIN" ]; then
  BIN="$(command -v mihomo || true)"
fi
if [ -n "$BIN" ] && [ -x "$BIN" ]; then
  _tlog="$(mktemp)"
  if "$BIN" -t -d "$OUT_DIR" -f "$OUT" >"$_tlog" 2>&1; then
    echo "Config validation: OK ($BIN -t)"
  else
    echo "ERROR: config validation failed ($BIN -t). Last lines:" >&2
    tail -20 "$_tlog" >&2
    rm -f "$_tlog"
    exit 1
  fi
  rm -f "$_tlog"
else
  echo "WARN: mihomo binary not found; skipping -t validation (install-service.sh validates)" >&2
fi
