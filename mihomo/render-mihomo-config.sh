#!/usr/bin/env bash
# Sibling Docs: mihomo/README.md | Decisions: mihomo/DECISIONS.md
# Generates the full-switch Mihomo config for selectable routing presets
# (PRESET=full|proton|warp|split, default full; ADR-019). Real keys live only
# in the root-owned render. DRY_RUN=1 prints masked config.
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
# Selectable routing preset (ADR-019):
#   full   - default: ads REJECT, AI/Google/Spotify via Proton, porn/torrent via Free-NL, MATCH WARP
#   proton - simple all-Proton: zero split rules (ads opt-in), MATCH via-proton
#   warp   - simple all-WARP: zero split rules (ads opt-in), MATCH via-warp
#   split  - AI/Google/Spotify via Proton, ads REJECT, MATCH via-warp (no Free-NL)
PRESET="${PRESET:-full}"
case "$PRESET" in
  full|proton|warp|split) ;;
  *) echo "ERROR: PRESET must be one of full, proton, warp, split (got '$PRESET')" >&2; exit 1 ;;
esac
# Reject retired US env gates (ADR-014) across every preset so callers cannot
# silently fail open when trying to disable or override the retired US exit.
if [ "${FREE_US_ENABLED+x}" = "x" ] || [ "${FREE_US_URL+x}" = "x" ]; then
  echo "ERROR: FREE_US_ENABLED and FREE_US_URL were replaced by FREE_NL_ENABLED and FREE_NL_URL (ADR-014)" >&2
  exit 1
fi
# Optional third exit (ADR-014): supported only with PRESET=full. Non-full
# presets fail closed if FREE_NL_ENABLED is set to anything other than 0 or if
# FREE_NL_URL is supplied, preventing silent ignore of caller intent.
if [ "$PRESET" = "full" ]; then
  FREE_NL_ENABLED="${FREE_NL_ENABLED:-1}"
  FREE_NL_URL="${FREE_NL_URL:-https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/country/NL/clash-0001.yaml}"
  case "$FREE_NL_ENABLED" in
    0|1) ;;
    *) echo "ERROR: FREE_NL_ENABLED must be 0 or 1 (got '$FREE_NL_ENABLED')" >&2; exit 1 ;;
  esac
  # Selectable free-NL category set (task 18). Comma list of allow-listed
  # category-* bases; default preserves historical behavior (category-porn).
  # Empty disables all category rules but keeps torrent signals. Use +x (not
  # :-) so an explicitly empty value is honored instead of reset to default.
  if [ "${FREE_NL_CATEGORIES+x}" != "x" ]; then
    FREE_NL_CATEGORIES="category-porn"
  fi
  if [ "$FREE_NL_ENABLED" = "0" ]; then
    FREE_NL_CATEGORIES=""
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
  # Validate FREE_NL_CATEGORIES (comma list, allow-list, no injection).
  if [ -n "$FREE_NL_CATEGORIES" ]; then
    case "$FREE_NL_CATEGORIES" in
      *[[:space:]\"\'#\\]*) echo "ERROR: FREE_NL_CATEGORIES must not contain whitespace, quotes, '#', or backslashes" >&2; exit 1 ;;
    esac
    IFS=',' read -ra _fnl_cats <<< "$FREE_NL_CATEGORIES"
    for _c in "${_fnl_cats[@]}"; do
      [ -z "$_c" ] && { echo "ERROR: FREE_NL_CATEGORIES contains an empty entry" >&2; exit 1; }
      case "$_c" in
        category-porn|category-pt|category-public-tracker|category-proxy-tunnels|category-vpnservices|category-cryptocurrency|category-betting-ru) ;;
        *) echo "ERROR: FREE_NL_CATEGORIES contains unsupported category '$_c'" >&2; exit 1 ;;
      esac
    done
  fi
else
  if [ "${FREE_NL_ENABLED+x}" = "x" ] && [ "$FREE_NL_ENABLED" != "0" ]; then
    echo "ERROR: FREE_NL_ENABLED='$FREE_NL_ENABLED' is only supported with PRESET=full (got PRESET='$PRESET')" >&2
    exit 1
  fi
  if [ "${FREE_NL_URL+x}" = "x" ]; then
    echo "ERROR: FREE_NL_URL is only supported with PRESET=full (got PRESET='$PRESET')" >&2
    exit 1
  fi
  FREE_NL_ENABLED="0"
  FREE_NL_URL=""
  FREE_NL_CATEGORIES=""
fi
# Server-side ad blocking (ADR-018/019): defaults on in full/split and off in
# simple proton/warp presets so simple mode emits zero external rule-providers
# unless the operator explicitly opts in with ADS_BLOCK_ENABLED=1.
case "$PRESET" in
  full|split) _default_ads="1" ;;
  proton|warp) _default_ads="0" ;;
esac
ADS_BLOCK_ENABLED="${ADS_BLOCK_ENABLED:-$_default_ads}"
case "$ADS_BLOCK_ENABLED" in
  0|1) ;;
  *) echo "ERROR: ADS_BLOCK_ENABLED must be 0 or 1 (got '$ADS_BLOCK_ENABLED')" >&2; exit 1 ;;
esac
# Selectable ads rule set (task 18): default keeps the historical category-ads-all
# for backward compat; operators may opt into a lighter or telemetry-inclusive set.
ADS_CATEGORY="${ADS_CATEGORY:-category-ads-all}"
case "$ADS_CATEGORY" in
  category-ads|category-ads-all|category-ads-and-telemetry|category-ads-ir) ;;
  *) echo "ERROR: ADS_CATEGORY must be one of category-ads, category-ads-all, category-ads-and-telemetry, category-ads-ir (got '$ADS_CATEGORY')" >&2; exit 1 ;;
esac
# Derive preset capabilities so outbounds, secret parsing, sniffer, and rules
# stay consistent from one single source of truth.
USE_PROTON=0
USE_WARP=0
USE_SPLIT_RULES=0
MATCH_TARGET=""
case "$PRESET" in
  full|split)
    USE_PROTON=1
    USE_WARP=1
    USE_SPLIT_RULES=1
    MATCH_TARGET="via-warp"
    ;;
  proton)
    USE_PROTON=1
    MATCH_TARGET="via-proton"
    ;;
  warp)
    USE_WARP=1
    MATCH_TARGET="via-warp"
    ;;
esac
# Align default server DNS with the active preset's exit tunnel (ADR-021) so
# DNS geolocation matches data egress across all four presets.
DNS_DEFAULT_TARGET="$MATCH_TARGET"
# Sniffing + qtype-65 stripping are required whenever domain-based routing or
# domain ad blocking is active; simple single-exit presets disable both for
# lower latency and native ECH passthrough (ADR-013/019).
USE_SNIFFER=0
DISABLE_QTYPE_65="false"
if [ "$USE_SPLIT_RULES" = "1" ] || [ "$ADS_BLOCK_ENABLED" = "1" ]; then
  USE_SNIFFER=1
  DISABLE_QTYPE_65="true"
fi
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
  # Parse and require only the secret files the active preset actually uses
  # (ADR-019). Unused upstreams stay on dummy keys and are omitted from YAML.
  if [ "$USE_PROTON" = "1" ]; then
    parse_proton
    if [ "$DRY_RUN" != "1" ] && [ "$P_PRIV" = "$DUMMY_KEY" ]; then
      echo "ERROR: Proton private key not readable from $PROTON_CONF (real render requires it; dummy fallback is preview-only)" >&2
      exit 1
    fi
  fi
  if [ "$USE_WARP" = "1" ]; then
    parse_warp_masque
    if [ "$DRY_RUN" != "1" ] && { [ "$W_PRIV" = "$DUMMY_KEY" ] || [ "$W_PUB" = "$DUMMY_KEY" ]; }; then
      echo "ERROR: WARP MASQUE keys not readable from $USQUE_CONF (real render requires them; dummy fallback is preview-only)" >&2
      exit 1
    fi
  fi
  # ADR-014 optional free-NL exit: provider + url-test group, porn rule
  # provider, and torrent-signal rules. Empty when FREE_NL_ENABLED=0 so the
  # heredoc below expands to the pre-existing shape. No filter: ss, vless,
  # vmess, trojan, and hysteria2 in the clash file all stay eligible.
  local free_nl_block="" free_nl_category_block="" free_nl_rules_block=""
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
    # Build one provider block + one RULE-SET line per selected category.
    # De-duplicate and sort for deterministic output.
    _fnl_seen=""
    _fnl_cats_sorted=""
    if [ -n "$FREE_NL_CATEGORIES" ]; then
      IFS=',' read -ra _fnl_arr <<< "$FREE_NL_CATEGORIES"
      for _c in "${_fnl_arr[@]}"; do
        case " $_fnl_seen " in *" $_c "*) continue ;; esac
        _fnl_seen="$_fnl_seen $_c"
        _fnl_cats_sorted="$_fnl_cats_sorted $_c"
      done
    fi
    free_nl_category_block=""
    free_nl_rules_block=""
    for _c in $_fnl_cats_sorted; do
      if [ -z "$free_nl_category_block" ]; then
        free_nl_category_block="  $_c:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/$_c.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/$_c.mrs"
      else
        free_nl_category_block="$free_nl_category_block
  $_c:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/$_c.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/$_c.mrs"
      fi
      if [ -z "$free_nl_rules_block" ]; then
        free_nl_rules_block="  - RULE-SET,$_c,via-free-nl"
      else
        free_nl_rules_block="$free_nl_rules_block
  - RULE-SET,$_c,via-free-nl"
      fi
    done
    # Always keep the torrent signals and explicit overrides.
    if [ -n "$free_nl_rules_block" ]; then
      free_nl_rules_block="$free_nl_rules_block
  - DOMAIN-SUFFIX,onlyfans.com,via-free-nl
  - DOMAIN-SUFFIX,fansly.com,via-free-nl
  - DOMAIN-SUFFIX,fux.com,via-free-nl
  - DOMAIN-KEYWORD,torrent,via-free-nl
  - DST-PORT,6881-6889,via-free-nl"
    else
      free_nl_rules_block="  - DOMAIN-SUFFIX,onlyfans.com,via-free-nl
  - DOMAIN-SUFFIX,fansly.com,via-free-nl
  - DOMAIN-SUFFIX,fux.com,via-free-nl
  - DOMAIN-KEYWORD,torrent,via-free-nl
  - DST-PORT,6881-6889,via-free-nl"
    fi
  fi
  # ADR-018 server-side ad blocking: MetaCubeX category-ads-all.mrs domain
  # rule-provider and REJECT rule. Empty when ADS_BLOCK_ENABLED=0 so operators
  # have instant single-command rollback without modifying tracked scripts.
  local ads_provider_block="" ads_rules_block=""
  if [ "$ADS_BLOCK_ENABLED" = "1" ]; then
    ads_provider_block="  $ADS_CATEGORY:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/$ADS_CATEGORY.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/$ADS_CATEGORY.mrs"
    ads_rules_block="  - RULE-SET,$ADS_CATEGORY,REJECT"
  fi
cat <<YAML_EOF
# Generated by render-mihomo-config.sh — preset=$PRESET ads=$ADS_BLOCK_ENABLED free_nl=$FREE_NL_ENABLED (secrets only in root-owned real render; DRY_RUN masked).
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
YAML_EOF
  # Sniffer stays on whenever domain rules or ads need SNI; simple single-exit
  # presets emit a disabled block so ECH can pass through (ADR-013/019).
  if [ "$USE_SNIFFER" = "1" ]; then
    cat <<'SNIFFER_ON_EOF'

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
SNIFFER_ON_EOF
  else
    cat <<'SNIFFER_OFF_EOF'

sniffer:
  enable: false
SNIFFER_OFF_EOF
  fi
  # ADR-021/022: tunnel server DNS through each preset's active exit so DNS
  # geolocation matches data egress across all four presets while preserving
  # redir-host, ARC cache, and full dual-stack IPv4+IPv6 support.
  # Local listener 198.19.0.1:53 on lo (prepared by tailscale-dns-hook.sh)
  # lets VPS tailscaled forward exit-node DNS into Mihomo via kernel table
  # local (priority 0, ahead of Tailscale rule 5210 fwmark 0x80000) without
  # exposing port 53 on public ens3 or triggering publicdns.go DoH upgrades.
  # Bootstrap, provider, and Tailscale control-plane DNS stay direct
  # [1.1.1.1, 1.0.0.1] (zero 8.8.8.8) so tunnel startup never deadlocks.
  cat <<YAML_EOF

dns:
  enable: true
  listen: 198.19.0.1:53
  ipv6: true
  ipv6-timeout: 300
  cache-algorithm: arc
  enhanced-mode: redir-host
  default-nameserver: [1.1.1.1, 1.0.0.1]
  nameserver-policy:
    '+.ts.net': '100.100.100.100'
    '+.tailscale.com': [1.1.1.1, 1.0.0.1]
    '+.tailscale.io': [1.1.1.1, 1.0.0.1]
YAML_EOF
  # In full and split presets, resolve Proton-routed AI (OpenAI, Anthropic,
  # Grok/xAI), Google, and Spotify domains via #via-proton so their DNS matches
  # their US Proton exit (ADR-021/023). x.com and twitter.com stay on default WARP.
  if [ "$USE_SPLIT_RULES" = "1" ]; then
    cat <<'SPLIT_DNS_POLICY_EOF'
    'rule-set:openai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    'rule-set:anthropic': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    'rule-set:xai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    'rule-set:google': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    'rule-set:spotify': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.openai.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.chatgpt.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.anthropic.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.claude.ai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.grok.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.x.ai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.grok.x.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.grokbot.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.grokipedia.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.gemini.google.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.googleapis.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.spotify.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
    '+.scdn.co': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
SPLIT_DNS_POLICY_EOF
  fi
  cat <<YAML_EOF
  nameserver:
    - 1.1.1.1#$DNS_DEFAULT_TARGET
    - 1.0.0.1#$DNS_DEFAULT_TARGET
  direct-nameserver: [1.1.1.1, 1.0.0.1]
  direct-nameserver-follow-policy: false
  proxy-server-nameserver: [1.1.1.1, 1.0.0.1]
  disable-qtype-65: $DISABLE_QTYPE_65

proxies:
YAML_EOF
  # Emit only the upstream outbounds required by the active preset (ADR-019).
  if [ "$USE_PROTON" = "1" ]; then
    cat <<YAML_EOF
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
YAML_EOF
  fi
  if [ "$USE_WARP" = "1" ]; then
    cat <<YAML_EOF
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
YAML_EOF
  fi
  cat <<YAML_EOF
  - {name: via-physical, type: direct, interface-name: $PHYS_IFACE, ip-version: dual}
  - {name: via-tailscale, type: direct, interface-name: $TS_IFACE, ip-version: dual}
YAML_EOF
  # Free-NL provider and url-test group exist only when PRESET=full enables them.
  if [ -n "$free_nl_block" ]; then
    printf '%s\n' "$free_nl_block"
  fi
  # Build rule-providers only for active domain sets. Simple presets with ads
  # off omit the entire rule-providers key so Mihomo does not fetch unused lists.
  local rule_providers_block=""
  if [ "$USE_SPLIT_RULES" = "1" ]; then
    rule_providers_block="$(cat <<'SPLIT_RP_EOF'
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
  xai:
    type: http
    behavior: domain
    format: mrs
    interval: 86400
    proxy: DIRECT
    path: ./rules/xai.mrs
    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/xai.mrs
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
SPLIT_RP_EOF
)"
  fi
  if [ -n "$ads_provider_block" ]; then
    if [ -n "$rule_providers_block" ]; then
      rule_providers_block="${rule_providers_block}
${ads_provider_block}"
    else
      rule_providers_block="$ads_provider_block"
    fi
  fi
  if [ -n "$free_nl_category_block" ]; then
    if [ -n "$rule_providers_block" ]; then
      rule_providers_block="${rule_providers_block}
${free_nl_category_block}"
    else
      rule_providers_block="$free_nl_category_block"
    fi
  fi
  if [ -n "$rule_providers_block" ]; then
    printf 'rule-providers:\n%s\n' "$rule_providers_block"
  fi
  # Infrastructure guards are mandatory on every preset, including simple modes.
  cat <<'RULES_GUARD_EOF'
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
RULES_GUARD_EOF
  if [ -n "$ads_rules_block" ]; then
    printf '%s\n' "$ads_rules_block"
  fi
  # Domain split rules apply only to full and split presets (ADR-019/023).
  # Grok/xAI are pinned explicitly without pulling x.com or twitter.com onto Proton.
  if [ "$USE_SPLIT_RULES" = "1" ]; then
    cat <<'SPLIT_RULES_EOF'
  - DOMAIN-SUFFIX,openai.com,via-proton
  - DOMAIN-SUFFIX,chatgpt.com,via-proton
  - DOMAIN-SUFFIX,anthropic.com,via-proton
  - DOMAIN-SUFFIX,claude.ai,via-proton
  - DOMAIN-SUFFIX,grok.com,via-proton
  - DOMAIN-SUFFIX,x.ai,via-proton
  - DOMAIN-SUFFIX,grok.x.com,via-proton
  - DOMAIN-SUFFIX,grokbot.com,via-proton
  - DOMAIN-SUFFIX,grokipedia.com,via-proton
  - DOMAIN-SUFFIX,gemini.google.com,via-proton
  - DOMAIN-SUFFIX,googleapis.com,via-proton
  - DOMAIN-SUFFIX,spotify.com,via-proton
  - DOMAIN-SUFFIX,scdn.co,via-proton
  - RULE-SET,openai,via-proton
  - RULE-SET,anthropic,via-proton
  - RULE-SET,xai,via-proton
  - RULE-SET,google,via-proton
  - RULE-SET,spotify,via-proton
  - GEOIP,google,via-proton,no-resolve
SPLIT_RULES_EOF
  fi
  if [ -n "$free_nl_rules_block" ]; then
    printf '%s\n' "$free_nl_rules_block"
  fi
  printf '  - MATCH,%s\n' "$MATCH_TARGET"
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
echo "Rendered $OUT (preset: $PRESET, physical subnet: $ENS3_SUBNET)"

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
