#!/usr/bin/env bash
# Sibling Docs: mihomo/README.md | Decisions: mihomo/DECISIONS.md
# Post-enable verification for the full-switch Mihomo routing layer.
# Exit 0 only when all hard checks pass; API chain checks are WARN-level.
set -uo pipefail
# DSP exception: no -e here by design. Failures must accumulate in FAIL so a
# single run reports every broken gate instead of stopping at the first.

FAIL=0
pass() { echo "  OK  $1"; }
fail() { echo "  FAIL $1"; FAIL=$((FAIL + 1)); }
warn() { echo "  WARN $1"; }

# Validate routing preset and dependent toggles upfront (ADR-014/018/019).
PRESET="${PRESET:-full}"
case "$PRESET" in
  full|proton|warp|split) ;;
  *) echo "ERROR: PRESET must be one of full, proton, warp, split (got '$PRESET')" >&2; exit 1 ;;
esac
if [ "${FREE_US_ENABLED+x}" = "x" ] || [ "${FREE_US_URL+x}" = "x" ]; then
  echo "ERROR: legacy FREE_US_ENABLED/FREE_US_URL set; use FREE_NL_ENABLED/FREE_NL_URL (ADR-014)" >&2
  exit 1
fi
if [ "$PRESET" = "full" ]; then
  FREE_NL_ENABLED="${FREE_NL_ENABLED:-1}"
  case "$FREE_NL_ENABLED" in
    0|1) ;;
    *) echo "ERROR: FREE_NL_ENABLED must be 0 or 1 (got '$FREE_NL_ENABLED')" >&2; exit 1 ;;
  esac
else
  if [ "${FREE_NL_ENABLED+x}" = "x" ] && [ "$FREE_NL_ENABLED" != "0" ]; then
    echo "ERROR: FREE_NL_ENABLED='$FREE_NL_ENABLED' is only supported with PRESET=full (got PRESET='$PRESET')" >&2
    exit 1
  fi
  FREE_NL_ENABLED="0"
fi
case "$PRESET" in
  full|split) _default_ads="1" ;;
  proton|warp) _default_ads="0" ;;
esac
ADS_BLOCK_ENABLED="${ADS_BLOCK_ENABLED:-$_default_ads}"
case "$ADS_BLOCK_ENABLED" in
  0|1) ;;
  *) echo "ERROR: ADS_BLOCK_ENABLED must be 0 or 1 (got '$ADS_BLOCK_ENABLED')" >&2; exit 1 ;;
esac
ADS_CATEGORY="${ADS_CATEGORY:-category-ads-all}"
case "$ADS_CATEGORY" in
  category-ads|category-ads-all|category-ads-and-telemetry|category-ads-ir) ;;
  *) echo "ERROR: ADS_CATEGORY must be one of category-ads, category-ads-all, category-ads-and-telemetry, category-ads-ir (got '$ADS_CATEGORY')" >&2; exit 1 ;;
esac
if [ "$PRESET" = "full" ]; then
  if [ "${FREE_NL_CATEGORIES+x}" != "x" ]; then FREE_NL_CATEGORIES="category-porn"; fi
  if [ "${FREE_NL_ENABLED:-1}" = "0" ]; then FREE_NL_CATEGORIES=""; fi
  if [ -n "$FREE_NL_CATEGORIES" ]; then
    case "$FREE_NL_CATEGORIES" in
      *[[:space:]\"\'#\\]*) echo "ERROR: FREE_NL_CATEGORIES must not contain whitespace, quotes, '#', or backslashes" >&2; exit 1 ;;
    esac
    IFS=',' read -ra _fnl_probe_cats <<< "$FREE_NL_CATEGORIES"
    for _c in "${_fnl_probe_cats[@]}"; do
      [ -z "$_c" ] && { echo "ERROR: FREE_NL_CATEGORIES contains an empty entry" >&2; exit 1; }
      case "$_c" in
        category-porn|category-pt|category-public-tracker|category-proxy-tunnels|category-vpnservices|category-cryptocurrency|category-betting-ru) ;;
        *) echo "ERROR: FREE_NL_CATEGORIES contains unsupported category '$_c'" >&2; exit 1 ;;
      esac
    done
  fi
else
  FREE_NL_CATEGORIES=""
fi
echo "== Probe preset: $PRESET (free_nl=$FREE_NL_ENABLED, ads=$ADS_BLOCK_ENABLED, ads_category=$ADS_CATEGORY) =="

echo "== Mihomo service / TUN =="
if [ "$(systemctl is-active mihomo.service 2>/dev/null)" = "active" ]; then pass "mihomo.service active"; else fail "mihomo.service not active"; fi
if ip link show dev mihomo0 >/dev/null 2>&1; then pass "TUN interface mihomo0 exists"; else fail "no mihomo0 interface"; fi
addr_now="$(ip -o addr show dev mihomo0 2>/dev/null || true)"
if printf '%s' "$addr_now" | grep -q 'inet6'; then pass "TUN IPv6 address present"; else fail "TUN IPv6 address missing"; fi
if ip rule show | grep -q '9000:'; then pass "auto-route rule 9000 present"; else fail "no ip rule 9000 found — TUN capture inactive (check ip rule show)"; fi
if ip -6 rule show | grep -q '9000:'; then pass "auto-route IPv6 rule 9000 present"; else fail "no IPv6 ip rule 9000 found — TUN IPv6 capture inactive (check ip -6 rule show)"; fi
if ip -6 route show table 2022 2>/dev/null | grep -q '^default'; then pass "IPv6 default route in table 2022"; else fail "no IPv6 default route in table 2022"; fi

echo "== Kernel coexistence (must be absent) =="
if [ "$(systemctl is-active wg-quick@proton.service 2>/dev/null)" = "active" ]; then fail "wg-quick@proton active: duplicate Proton key (full-switch forbids it)"; else pass "kernel proton unit inactive"; fi
if [ "$(systemctl is-active usque-nativetun.service 2>/dev/null)" = "active" ]; then fail "usque-nativetun active: duplicate default path"; else pass "kernel usque tunnel unit inactive"; fi
if [ "$(systemctl is-active usque-warp-socks.service 2>/dev/null)" = "active" ]; then fail "usque-warp-socks active: legacy SOCKS5 adapter should be retired"; else pass "usque-warp-socks retired/inactive"; fi
for f in /etc/usque /etc/usque/config.json; do
  # Proton-only hosts may omit WARP account files; other presets still require
  # restricted root-owned perms whenever the path exists (ADR-019).
  if [ "$PRESET" = "proton" ] && [ ! -e "$f" ]; then
    pass "$f not required for PRESET=proton"
    continue
  fi
  mode="$(stat -c '%a %U:%G' "$f" 2>/dev/null || sudo -n stat -c '%a %U:%G' "$f" 2>/dev/null || echo MISSING)"
  case "$f:$mode" in
    /etc/usque:750\ root:usque|/etc/usque:700\ root:root|/etc/usque/config.json:640\ root:usque|/etc/usque/config.json:600\ root:root) pass "$f perms $mode" ;;
    *) fail "$f perms $mode (expected restricted root-owned perms)" ;;
  esac
done

echo "== Outbounds (preset=$PRESET) =="
_proxy_type_check() {
  # Parse /proxies/<name> JSON safely (fail closed on non-dict/malformed JSON)
  # and verify the live outbound matches the expected Mihomo adapter type.
  local name="$1" want="$2" http_code="$3" body_file="$4"
  if [ "$http_code" != "200" ]; then
    fail "$name outbound check failed (HTTP '${http_code:-err}', expected 200)"
    return
  fi
  local got
  if got="$(python3 - "$body_file" <<'PY'
import json, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as fh:
        data = json.load(fh)
except (OSError, ValueError):
    raise SystemExit(2)
if not isinstance(data, dict):
    raise SystemExit(2)
val = data.get("type")
if not isinstance(val, str) or not val:
    raise SystemExit(3)
print(val)
PY
  )"; then
    if [ "$got" = "$want" ]; then
      pass "$name outbound type=$got"
    else
      fail "$name outbound type='$got', expected $want"
    fi
  else
    fail "$name outbound payload invalid in /proxies/$name"
  fi
}
_proxy_absent_check() {
  # Fail closed: only HTTP 404 proves an unused outbound is absent from live config.
  local name="$1" http_code="$2"
  case "$http_code" in
    404) pass "$name outbound absent as expected for PRESET=$PRESET (HTTP 404)" ;;
    200) fail "$name outbound unexpectedly present for PRESET=$PRESET (HTTP 200)" ;;
    *) fail "$name absence check failed (HTTP '${http_code:-err}', expected 404)" ;;
  esac
}
_probe_proxy_type() {
  local name="$1" want="$2" tmp code
  tmp="$(mktemp)"
  code="$(curl -s -o "$tmp" -w '%{http_code}' -m 5 "http://127.0.0.1:9090/proxies/$name" || true)"
  _proxy_type_check "$name" "$want" "$code" "$tmp"
  rm -f "$tmp"
}
_probe_proxy_absent() {
  local name="$1" code
  code="$(curl -sS -o /dev/null -w '%{http_code}' -m 5 "http://127.0.0.1:9090/proxies/$name" || true)"
  _proxy_absent_check "$name" "$code"
}
case "$PRESET" in
  full|split)
    _probe_proxy_type "via-proton" "WireGuard"
    _probe_proxy_type "via-warp" "Masque"
    ;;
  proton)
    _probe_proxy_type "via-proton" "WireGuard"
    _probe_proxy_absent "via-warp"
    ;;
  warp)
    _probe_proxy_type "via-warp" "Masque"
    _probe_proxy_absent "via-proton"
    ;;
esac

echo "== Real-IP DNS (redir-host, no fake-ip, ADR-011/020/021/022) =="
# Verify Mihomo returns real public IPv4/IPv6 answers (never fake-ip, CGNAT,
# private, or ULA ranges that trigger SSRF guards in tools such as blowsh)
# and report measured dig query latency in milliseconds (warn only if >500ms).
_dns_check() {
  local host="$1" rtype="$2" raw_out="$3"
  local family="IPv4"
  if [ "$rtype" = "AAAA" ]; then family="IPv6"; fi
  local parsed ip ms
  if parsed="$(DIG_OUT="$raw_out" RTYPE="$rtype" python3 - <<'PY'
import ipaddress, os, re, sys
rtype = os.environ["RTYPE"].upper()
want_ver = 4 if rtype == "A" else 6
text = os.environ.get("DIG_OUT", "")
m_qt = re.search(r";;\s*Query time:\s*(\d+)\s*msec", text)
ms = int(m_qt.group(1)) if m_qt else -1
fake_net = ipaddress.ip_network("198.18.0.0/15")
cgnat_net = ipaddress.ip_network("100.64.0.0/10")
found_ip = ""
first_bad = ""
for line in text.splitlines():
    s = line.strip()
    if not s or s.startswith(";"):
        continue
    parts = s.split()
    if len(parts) >= 5 and parts[3].upper() == rtype:
        try:
            addr = ipaddress.ip_address(parts[4])
        except ValueError:
            continue
        if addr.version != want_ver:
            continue
        is_blocked_v4 = addr.version == 4 and (addr in fake_net or addr in cgnat_net)
        if addr.is_global and not addr.is_private and not addr.is_multicast and not is_blocked_v4:
            found_ip = addr.compressed
            break
        if not first_bad:
            first_bad = addr.compressed
if found_ip:
    print(f"{found_ip} {ms}")
    raise SystemExit(0)
print(first_bad or "empty")
raise SystemExit(1)
PY
  )"; then
    read -r ip ms <<<"$parsed"
    local ms_label="unknown"
    if [ "$ms" -ge 0 ]; then ms_label="${ms}ms"; fi
    pass "real $family DNS via redir-host ($host -> $ip, $ms_label)"
    if [ "$ms" -gt 500 ]; then
      warn "DNS query for $host $rtype took ${ms}ms (>500ms)"
    fi
  else
    fail "expected real public $family for $host, got '${parsed:-empty}'"
  fi
}
_dns4_raw="$(dig +noall +answer +stats +time=5 @1.1.1.1 ipleak.net A 2>/dev/null || true)"
_dns_check "ipleak.net" "A" "$_dns4_raw"
_dns6_raw="$(dig +noall +answer +stats +time=5 @1.1.1.1 ipleak.net AAAA 2>/dev/null || true)"
_dns_check "ipleak.net" "AAAA" "$_dns6_raw"
_dns_tunnel_check() {
  # Verify rendered/live /etc/mihomo/config.yaml aligns DNS with the active
  # preset's exit tunnel (#via-proton or #via-warp), keeps split policy on
  # full/split only, and removes 8.8.8.8 (ADR-021). Fails closed if unreadable.
  local preset="$1" cfg_text="$2"
  if [ -z "$cfg_text" ]; then
    fail "DNS tunnel alignment unreadable in /etc/mihomo/config.yaml (root required)"
    return
  fi
  local msg
  if msg="$(CFG_TEXT="$cfg_text" PRESET_NAME="$preset" python3 - <<'PY'
import os, re, sys

preset = os.environ["PRESET_NAME"]
text = os.environ.get("CFG_TEXT", "")
# Extract top-level dns: block cleanly, ignoring comments.
lines = text.splitlines()
in_dns = False
dns_lines = []
for ln in lines:
    if re.match(r"^dns:\s*(#.*)?$", ln):
        in_dns = True
        continue
    if in_dns:
        if re.match(r"^[A-Za-z0-9_-]+:", ln):
            break
        if re.match(r"^\s*#", ln):
            continue
        # Strip inline YAML comments only (whitespace before '#') so proxy
        # suffixes like 1.1.1.1#via-proton and 1.0.0.1#via-warp stay intact.
        stripped = re.sub(r"\s+#.*$", "", ln).rstrip()
        if stripped:
            dns_lines.append(stripped)

if not dns_lines:
    print("missing dns section")
    raise SystemExit(1)

dns_joined = "\n".join(dns_lines)
if "8.8.8.8" in dns_joined:
    print("unexpected 8.8.8.8 in dns section")
    raise SystemExit(1)

want_default = "via-proton" if preset == "proton" else "via-warp"
listen_val = ""
ns_entries = []
policy_lines = []
sub = ""
for ln in dns_lines:
    m_listen = re.match(r"^  listen:\s*['\"]?([^'\"]+)['\"]?$", ln)
    if m_listen:
        listen_val = m_listen.group(1).strip()
        continue
    m_sub = re.match(r"^  ([A-Za-z0-9_-]+):", ln)
    if m_sub:
        sub = m_sub.group(1)
        continue
    if sub == "nameserver":
        m_item = re.match(r"^\s*-\s*['\"]?([^'\"]+)['\"]?$", ln)
        if m_item:
            ns_entries.append(m_item.group(1).strip())
    elif sub == "nameserver-policy":
        policy_lines.append(ln.strip())

if listen_val != "198.19.0.1:53":
    print(f"listen={listen_val!r}, expected '198.19.0.1:53'")
    raise SystemExit(1)

want_ns = [f"1.1.1.1#{want_default}", f"1.0.0.1#{want_default}"]
if ns_entries != want_ns:
    print(f"nameserver={ns_entries!r}, expected {want_ns!r}")
    raise SystemExit(1)

for ctrl in ("+.tailscale.com", "+.tailscale.io"):
    if not any(
        ctrl in pl
        and "1.1.1.1" in pl
        and "1.0.0.1" in pl
        and "#via-" not in pl
        for pl in policy_lines
    ):
        print(f"missing direct nameserver-policy for {ctrl}")
        raise SystemExit(1)

policy_text = "\n".join(policy_lines)
xai_domains = ("+.grok.com", "+.x.ai", "+.grok.x.com", "+.grokbot.com", "+.grokipedia.com")
if preset in ("full", "split"):
    for rs in ("rule-set:openai", "rule-set:anthropic", "rule-set:xai", "rule-set:google", "rule-set:spotify"):
        if not any(rs in pl and "1.1.1.1#via-proton" in pl and "1.0.0.1#via-proton" in pl for pl in policy_lines):
            print(f"missing #via-proton nameserver-policy for {rs}")
            raise SystemExit(1)
    for dom in xai_domains:
        if not any(
            re.match(rf"^['\"]?{re.escape(dom)}['\"]?\s*:", pl)
            and "1.1.1.1#via-proton" in pl
            and "1.0.0.1#via-proton" in pl
            for pl in policy_lines
        ):
            print(f"missing #via-proton nameserver-policy for {dom}")
            raise SystemExit(1)
    for forbidden in ("+.x.com", "+.twitter.com"):
        if any(re.match(rf"^['\"]?{re.escape(forbidden)}['\"]?\s*:", pl) for pl in policy_lines):
            print(f"forbidden nameserver-policy for {forbidden}")
            raise SystemExit(1)
    print(f"default=#{want_default}, split=#via-proton, listen=198.19.0.1:53, no 8.8.8.8")
else:
    if "rule-set:" in policy_text:
        print(f"unexpected rule-set policy in PRESET={preset}")
        raise SystemExit(1)
    for dom in xai_domains:
        if any(re.match(rf"^['\"]?{re.escape(dom)}['\"]?\s*:", pl) for pl in policy_lines):
            print(f"unexpected split domain policy {dom} in PRESET={preset}")
            raise SystemExit(1)
    print(f"default=#{want_default}, listen=198.19.0.1:53, no 8.8.8.8")
PY
  )"; then
    pass "DNS tunnel alignment matches PRESET=$preset ($msg)"
  else
    fail "DNS tunnel alignment mismatch for PRESET=$preset (${msg:-unknown})"
  fi
}
_dns_cfg_raw="$(cat /etc/mihomo/config.yaml 2>/dev/null || sudo -n cat /etc/mihomo/config.yaml 2>/dev/null || true)"
_dns_tunnel_check "$PRESET" "$_dns_cfg_raw"

echo "== Tailscale Exit-Node DNS Anti-Leak (ADR-022) =="
# Verify Mihomo's local DNS listener is bound strictly to 198.19.0.1:53 (never
# wildcard 0.0.0.0:53 or [::]:53 on public ens3), answers IPv4+IPv6, and routes
# Tailscale MagicDNS (100.100.100.100) through the active tunnel without leaking
# the physical VPS /24 subnet or Google Brussels resolvers.
_ss_udp53="$(ss -uln 2>/dev/null || true)"
if printf '%s\n' "$_ss_udp53" | grep -Eq '[[:space:]]198\.19\.0\.1:53([[:space:]]|$)'; then
  pass "Mihomo local DNS listener bound on 198.19.0.1:53"
else
  fail "Mihomo local DNS listener 198.19.0.1:53 not bound"
fi
if printf '%s\n' "$_ss_udp53" | grep -Eq '[[:space:]](0\.0\.0\.0|\*|\[::\]):53([[:space:]]|$)'; then
  fail "wildcard port 53 listener detected (public open-resolver risk)"
else
  pass "no wildcard port 53 listener on public interfaces"
fi

_dns_local4="$(dig +noall +answer +stats +time=5 @198.19.0.1 ipleak.net A 2>/dev/null || true)"
_dns_check "ipleak.net@198.19.0.1" "A" "$_dns_local4"
_dns_local6="$(dig +noall +answer +stats +time=5 @198.19.0.1 ipleak.net AAAA 2>/dev/null || true)"
_dns_check "ipleak.net@198.19.0.1" "AAAA" "$_dns_local6"

_tailscale_dns_leak_check() {
  # Validate whoami.ds.akahelp.net TXT returned via Tailscale 100.100.100.100:
  # reject empty replies, physical VPS /24 subnet leaks (e.g. 194.76.154.), and
  # Google Brussels resolvers (2a00:1450:400c:).
  local phys_prefix="$1" raw_txt="$2"
  local msg
  if msg="$(PHYS_PREFIX="$phys_prefix" RAW_TXT="$raw_txt" python3 - <<'PY'
import os, re, sys

phys = os.environ.get("PHYS_PREFIX", "").strip()
txt = os.environ.get("RAW_TXT", "").strip()
if not txt:
    print("empty whoami.ds.akahelp.net response via 100.100.100.100")
    raise SystemExit(1)
if phys and phys in txt:
    print(f"leaked physical VPS subnet {phys}* in exit-node DNS ({txt})")
    raise SystemExit(1)
if "2a00:1450:400c:" in txt:
    print(f"leaked Google Brussels resolver 2a00:1450:400c: ({txt})")
    raise SystemExit(1)
ips = re.findall(r'"ip"\s+"([^"]+)"', txt)
nss = re.findall(r'"ns"\s+"([^"]+)"', txt)
if not ips and not nss:
    print(f"missing ip/ns fields in TXT ({txt})")
    raise SystemExit(1)
summary = ", ".join(filter(None, [f"ip={ips[0]}" if ips else "", f"ns={nss[0]}" if nss else ""]))
print(summary)
PY
  )"; then
    pass "Tailscale exit-node DNS (@100.100.100.100) tunnel-aligned ($msg)"
  else
    fail "Tailscale exit-node DNS leak detected (${msg:-unknown})"
  fi
}

if systemctl is-active --quiet tailscaled.service 2>/dev/null; then
  if [ -f /etc/resolv.conf ] && grep -q 'generated by tailscale' /etc/resolv.conf; then
    _ts_bk_ns="$(awk '/^[[:space:]]*nameserver[[:space:]]+/ {print $2}' /etc/resolv.pre-tailscale-backup.conf 2>/dev/null || true)"
    if [ "$_ts_bk_ns" = "198.19.0.1" ]; then
      pass "/etc/resolv.pre-tailscale-backup.conf pinned exclusively to 198.19.0.1"
    else
      fail "/etc/resolv.pre-tailscale-backup.conf nameservers='$_ts_bk_ns', expected only '198.19.0.1'"
    fi
  fi
  _ts_dns4="$(dig +noall +answer +stats +time=5 @100.100.100.100 ipleak.net A 2>/dev/null || true)"
  _dns_check "ipleak.net@100.100.100.100" "A" "$_ts_dns4"
  _ts_dns6="$(dig +noall +answer +stats +time=5 @100.100.100.100 ipleak.net AAAA 2>/dev/null || true)"
  _dns_check "ipleak.net@100.100.100.100" "AAAA" "$_ts_dns6"

  _phys_dev="$(ip -4 route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')"
  _phys_ip=""
  if [ -n "$_phys_dev" ]; then
    _phys_ip="$(ip -4 -o addr show dev "$_phys_dev" 2>/dev/null | awk '{print $4; exit}' | cut -d/ -f1)"
  fi
  _phys_prefix=""
  if [ -n "$_phys_ip" ]; then
    _phys_prefix="$(printf '%s' "$_phys_ip" | awk -F. 'NF==4 {printf "%s.%s.%s.", $1, $2, $3}')"
  fi
  _ts_whoami="$(dig +time=5 +short @100.100.100.100 whoami.ds.akahelp.net TXT 2>/dev/null || true)"
  _tailscale_dns_leak_check "$_phys_prefix" "$_ts_whoami"
else
  warn "tailscaled.service inactive; skipping @100.100.100.100 exit-node DNS leak checks"
fi

echo "== Egress: default path (preset=$PRESET) =="
TRACE="$(curl -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
# Default MATCH target differs by preset: proton requires US Proton egress,
# while full/split/warp keep the WARP default and warn if loc is not FR.
case "$PRESET" in
  proton)
    printf '%s\n' "$TRACE" | grep -q '^warp=off' && pass "default egress warp=off" || fail "default egress not Proton (expected warp=off)"
    printf '%s\n' "$TRACE" | grep -q '^loc=US' && pass "default egress loc=US" || fail "default egress loc not US"
    ;;
  *)
    printf '%s\n' "$TRACE" | grep -q '^warp=on' && pass "default egress warp=on" || fail "default egress not WARP"
    printf '%s\n' "$TRACE" | grep -q '^loc=FR' && pass "default egress loc=FR" || warn "default egress loc not FR (check trace)"
    ;;
esac

_match_conn_chain() {
  # Parse a /connections JSON file and return the matching connection's chain
  # ("chain1|chain2"), "NO_CONN", or "API_FAIL". Matches metadata.host when
  # sniffer is enabled, or canonicalized IPv4/IPv6 metadata.destinationIP
  # against target_ips_csv when sniffer is disabled under redir-host (ADR-019).
  local json_file="$1" label="$2" target_ips_csv="$3"
  LABEL="$label" TARGET_IPS="$target_ips_csv" python3 - "$json_file" <<'PY'
import ipaddress, json, os, sys
label = os.environ["LABEL"].lower()
target_ips = set()
for raw in os.environ.get("TARGET_IPS", "").split(","):
    raw = raw.strip()
    if not raw:
        continue
    try:
        target_ips.add(ipaddress.ip_address(raw).compressed)
    except ValueError:
        pass
try:
    with open(sys.argv[1], "r", encoding="utf-8") as fh:
        data = json.load(fh)
except (OSError, ValueError):
    print("API_FAIL")
    raise SystemExit(0)
if not isinstance(data, dict):
    print("API_FAIL")
    raise SystemExit(0)
conns = data.get("connections")
if not isinstance(conns, list):
    print("API_FAIL")
    raise SystemExit(0)
for c in conns:
    if not isinstance(c, dict):
        continue
    meta = c.get("metadata")
    if not isinstance(meta, dict):
        continue
    host = (meta.get("host") or "").lower()
    dest_raw = (meta.get("destinationIP") or "").strip()
    dest_norm = ""
    if dest_raw:
        try:
            dest_norm = ipaddress.ip_address(dest_raw).compressed
        except ValueError:
            dest_norm = dest_raw
    if (host and label in host) or (dest_norm and dest_norm in target_ips):
        chains = c.get("chains")
        if isinstance(chains, list):
            print("|".join(str(x) for x in chains))
        else:
            print("")
        raise SystemExit(0)
print("NO_CONN")
PY
}

chain_assert() {
  # Holds a request open, then reads the live connection's chain from the
  # controller API. Resolves label IPs once from the same local DNS cache so
  # simple presets with sniffer.enable=false (empty metadata.host) still match
  # deterministically via canonical destinationIP (ADR-019).
  local label="$1" url="$2" want="$3"
  local _ips
  _ips="$(LABEL="$label" python3 - <<'PY'
import ipaddress, os, socket
ips = []
try:
    for info in socket.getaddrinfo(os.environ["LABEL"], None):
        addr = info[4][0].split("%", 1)[0]
        try:
            norm = ipaddress.ip_address(addr).compressed
        except ValueError:
            continue
        if norm not in ips:
            ips.append(norm)
except OSError:
    pass
print(",".join(ips))
PY
  )"
  curl -skL -m 20 --limit-rate 2k -o /dev/null "$url" >/dev/null 2>&1 &
  local pid=$!
  local _tmp _try=0 chains="NO_CONN"
  _tmp="$(mktemp)"
  while [ "$_try" -lt 8 ]; do
    sleep 0.5
    if curl -s -m 3 -o "$_tmp" http://127.0.0.1:9090/connections 2>/dev/null; then
      chains="$(_match_conn_chain "$_tmp" "$label" "$_ips")"
      if [ "$chains" != "NO_CONN" ]; then
        break
      fi
    else
      chains="API_FAIL"
    fi
    _try=$((_try + 1))
  done
  rm -f "$_tmp"
  kill "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
  case "$chains" in
    *"$want"*) pass "$label chained via $want" ;;
    NO_CONN) fail "$label chain unreadable (no live connection captured)" ;;
    API_FAIL) fail "$label chain unreadable (controller API failed)" ;;
    "") fail "$label chain empty" ;;
    *) fail "$label chained via $chains, expected $want" ;;
  esac
}

exit_proof() {
  # Proves the exit actually used for a domain by reading Cloudflare's trace
  # endpoint on that same domain (the rule matches the hostname, so this is
  # the real routing decision, not a proxy delay test).
  local label="$1" url="$2" want_loc="$3"
  local trace
  trace="$(curl -sk -m 20 "$url" 2>/dev/null || true)"
  if [ -z "$trace" ]; then
    fail "$label trace unreachable (no cdn-cgi/trace on this host)"
    return
  fi
  local loc ip
  loc="$(printf '%s\n' "$trace" | sed -n 's/^loc=//p' | head -1)"
  ip="$(printf '%s\n' "$trace" | sed -n 's/^ip=//p' | head -1)"
  if [ "$loc" = "$want_loc" ]; then
    pass "$label exits $loc ($ip)"
  else
    fail "$label exits $loc, expected $want_loc ($ip)"
  fi
}

# reachability() retired: chain_assert + exit_proof cover the proof
# (an HTTP status alone proves nothing about which exit was used).

echo "== Egress: preset routing proof =="
# Dispatch AI/Spotify/default chain proofs from the validated PRESET so a
# simple single-exit mode is not failed for missing split routing.
case "$PRESET" in
  full|split)
    exit_proof "chatgpt.com" "https://chatgpt.com/cdn-cgi/trace" "US"
    exit_proof "api.openai.com" "https://api.openai.com/cdn-cgi/trace" "US"
    chain_assert "docs.x.ai" "https://docs.x.ai/" "via-proton"
    chain_assert "grok.com" "https://grok.com/" "via-proton"
    chain_assert "open.spotify.com" "https://open.spotify.com/" "via-proton"
    chain_assert "gemini.google.com" "https://gemini.google.com/" "via-proton"
    chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-warp"
    ;;
  proton)
    exit_proof "chatgpt.com" "https://chatgpt.com/cdn-cgi/trace" "US"
    exit_proof "api.openai.com" "https://api.openai.com/cdn-cgi/trace" "US"
    chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-proton"
    chain_assert "gemini.google.com" "https://gemini.google.com/" "via-proton"
    ;;
  warp)
    _ai_trace="$(curl -sk -m 20 https://chatgpt.com/cdn-cgi/trace 2>/dev/null || true)"
    printf '%s\n' "$_ai_trace" | grep -q '^warp=on' && pass "chatgpt.com egress warp=on (PRESET=warp, no Proton split)" || fail "chatgpt.com egress not WARP under PRESET=warp"
    chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-warp"
    ;;
esac
_xai_provider_check() {
  # Validate /providers/rules JSON for the xai rule-provider (ADR-023):
  # full|split require HTTP 200 with Domain:MrsRule and positive int ruleCount;
  # proton|warp require HTTP 200 with xai absent. Fails closed on malformed JSON.
  local preset="$1" http_code="$2" json_file="$3"
  if [ "$http_code" != "200" ]; then
    fail "xai rule-provider check failed (HTTP '${http_code:-err}', expected 200)"
    return
  fi
  local msg
  if msg="$(PRESET_NAME="$preset" python3 - "$json_file" <<'PY'
import json, os, sys
preset = os.environ["PRESET_NAME"]
try:
    with open(sys.argv[1], "r", encoding="utf-8") as fh:
        data = json.load(fh)
except (OSError, ValueError):
    print("invalid JSON payload")
    raise SystemExit(2)
providers = data.get("providers") if isinstance(data, dict) else None
if not isinstance(providers, dict):
    print("missing providers dict")
    raise SystemExit(2)
entry = providers.get("xai")
if preset in ("full", "split"):
    if not isinstance(entry, dict):
        print("xai provider missing in /providers/rules")
        raise SystemExit(1)
    behavior = entry.get("behavior", "")
    fmt = entry.get("format", "")
    count = entry.get("ruleCount")
    if behavior != "Domain" or fmt != "MrsRule" or isinstance(count, bool) or not isinstance(count, int) or count <= 0:
        print(f"invalid xai provider metadata ({behavior}:{fmt}:{count!r})")
        raise SystemExit(3)
    print(f"{behavior}:{fmt}:{count}")
else:
    if "xai" in providers:
        print(f"unexpected xai provider present under PRESET={preset}")
        raise SystemExit(1)
    print(f"absent as expected for PRESET={preset}")
PY
  )"; then
    pass "xai rule-provider ($msg)"
  else
    fail "xai rule-provider check failed (${msg:-unknown})"
  fi
}
_xai_prov_tmp="$(mktemp)"
_xai_prov_code="$(curl -s -o "$_xai_prov_tmp" -w '%{http_code}' -m 5 http://127.0.0.1:9090/providers/rules || true)"
_xai_provider_check "$PRESET" "$_xai_prov_code" "$_xai_prov_tmp"
rm -f "$_xai_prov_tmp"

echo "== Free-NL provider exit (porn category, ADR-014) =="
if [ "$FREE_NL_ENABLED" = "1" ]; then
  # Chain proof first: it exercises the lazy url-test group, which only
  # materializes its provider node list after first use since a restart.
  chain_assert "pornhub.com" "https://www.pornhub.com/" "via-free-nl"
  # The provider node list materializes asynchronously during the first
  # health-check round after the group is exercised; poll a bounded budget.
  _free_nl_state=""
  for _try in $(seq 1 30); do
    _free_nl_state="$(curl -fsS -m 5 http://127.0.0.1:9090/proxies/via-free-nl 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); t=d.get("type",""); n=len(d.get("all") or []); print(f"{t}:{n}")' 2>/dev/null || true)"
    case "$_free_nl_state" in URLTest:[1-9]*) break ;; esac
    sleep 2
  done
  case "$_free_nl_state" in
    URLTest:[1-9]*) pass "via-free-nl group active ($_free_nl_state nodes)" ;;
    *) fail "via-free-nl group missing or empty (state='${_free_nl_state:-missing}', expected URLTest:>0)" ;;
  esac
else
  # Fail closed: only HTTP 404 proves absence. Timeouts, 000, or 5xx must fail.
  _free_nl_code="$(curl -sS -o /dev/null -w '%{http_code}' -m 5 http://127.0.0.1:9090/proxies/via-free-nl || true)"
  case "$_free_nl_code" in
    404) pass "FREE_NL_ENABLED=0: via-free-nl group absent (HTTP 404)" ;;
    200) fail "FREE_NL_ENABLED=0 but via-free-nl group still present in live config (HTTP 200)" ;;
    *) fail "FREE_NL_ENABLED=0: unexpected controller response for via-free-nl (HTTP '${_free_nl_code:-err}')" ;;
  esac
  # Provider absence is independent of the group: fail closed unless the
  # /providers/proxies payload is a dict and free-nl is missing.
  _free_nl_prov_tmp="$(mktemp)"
  _free_nl_prov_code="$(curl -sS -o "$_free_nl_prov_tmp" -w '%{http_code}' -m 5 http://127.0.0.1:9090/providers/proxies || true)"
  if [ "$_free_nl_prov_code" = "200" ]; then
    if python3 - "$_free_nl_prov_tmp" <<'PY'
import json, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as fh:
        data = json.load(fh)
except (OSError, ValueError):
    raise SystemExit(2)
providers = data.get("providers") if isinstance(data, dict) else None
if not isinstance(providers, dict):
    raise SystemExit(2)
if "free-nl" in providers:
    raise SystemExit(1)
PY
    then
      pass "FREE_NL_ENABLED=0: free-nl provider absent from /providers/proxies"
    else
      fail "FREE_NL_ENABLED=0 but free-nl provider still present or /providers/proxies payload invalid"
    fi
  else
    fail "FREE_NL_ENABLED=0: free-nl provider check failed (HTTP '${_free_nl_prov_code:-err}', expected 200)"
  fi
  rm -f "$_free_nl_prov_tmp"
fi
# Verify retired US leftovers are absent regardless of FREE_NL_ENABLED (ADR-014).
_free_us_proxy_code="$(curl -sS -o /dev/null -w '%{http_code}' -m 5 http://127.0.0.1:9090/proxies/via-free-us || true)"
case "$_free_us_proxy_code" in
  404) pass "retired via-free-us group absent (HTTP 404)" ;;
  *) fail "retired via-free-us group check failed (HTTP '${_free_us_proxy_code:-err}', expected 404)" ;;
esac
_free_us_prov_tmp="$(mktemp)"
_free_us_prov_code="$(curl -sS -o "$_free_us_prov_tmp" -w '%{http_code}' -m 5 http://127.0.0.1:9090/providers/proxies || true)"
if [ "$_free_us_prov_code" = "200" ]; then
  if python3 - "$_free_us_prov_tmp" <<'PY'
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as fh:
    providers = json.load(fh).get("providers")
if not isinstance(providers, dict):
    raise SystemExit(2)
if "free-us" in providers:
    raise SystemExit(1)
PY
  then
    pass "retired free-us provider absent from /providers/proxies"
  else
    fail "retired free-us provider still present or /providers/proxies payload invalid"
  fi
else
  fail "retired free-us provider check failed (HTTP '${_free_us_prov_code:-err}', expected 200)"
fi
rm -f "$_free_us_prov_tmp"
if [ -e /etc/mihomo/providers/free-us.yaml ] || [ -L /etc/mihomo/providers/free-us.yaml ]; then
  fail "retired cache /etc/mihomo/providers/free-us.yaml still exists"
elif [ "$(id -u)" -ne 0 ] && [ ! -x /etc/mihomo/providers ]; then
  fail "cannot verify /etc/mihomo/providers/free-us.yaml absence without root/execute access"
else
  pass "retired cache /etc/mihomo/providers/free-us.yaml absent"
fi

echo "== Ads blocking ($ADS_CATEGORY, ADR-018) =="
_ads_reject_check() {
  # Classify curl exit code and HTTP status for live REJECT proof:
  # only genuine TCP/TLS reject codes (7, 35, 52, 55, 56) with HTTP 000 pass.
  # DNS errors (rc=6) and timeouts (rc=28) fail explicitly so broken lookup or
  # silent drops can never masquerade as an immediate Mihomo REJECT.
  local rc="$1" http="$2"
  case "${rc}:${http}" in
    7:000|35:000|52:000|55:000|56:000)
      pass "doubleclick.net rejected immediately (curl rc=$rc, HTTP $http)" ;;
    6:*)
      fail "doubleclick.net DNS resolution failed before REJECT test (curl rc=6)" ;;
    28:*)
      fail "doubleclick.net timed out after 5s instead of immediate REJECT (curl rc=28)" ;;
    *)
      fail "doubleclick.net was not rejected as expected (curl rc=$rc, HTTP ${http:-empty})" ;;
  esac
}
_ads_prov_tmp="$(mktemp)"
_ads_prov_code="$(curl -s -o "$_ads_prov_tmp" -w '%{http_code}' -m 5 http://127.0.0.1:9090/providers/rules || true)"
if [ "${ADS_BLOCK_ENABLED:-1}" = "1" ]; then
  # Fail closed on non-200, malformed, or non-dict JSON; require Domain + MrsRule + positive int ruleCount.
  if [ "$_ads_prov_code" = "200" ]; then
    if _ads_prov_info="$(ADS_CATEGORY="$ADS_CATEGORY" python3 - "$_ads_prov_tmp" <<'PY'
import json, os, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as fh:
        data = json.load(fh)
except (OSError, ValueError):
    raise SystemExit(2)
providers = data.get("providers") if isinstance(data, dict) else None
if not isinstance(providers, dict):
    raise SystemExit(2)
entry = providers.get(os.environ["ADS_CATEGORY"])
if not isinstance(entry, dict):
    raise SystemExit(1)
behavior = entry.get("behavior", "")
fmt = entry.get("format", "")
count = entry.get("ruleCount")
if behavior != "Domain" or fmt != "MrsRule" or isinstance(count, bool) or not isinstance(count, int) or count <= 0:
    raise SystemExit(3)
print(f"{behavior}:{fmt}:{count}")
PY
    )"; then
      pass "$ADS_CATEGORY rule-provider active ($_ads_prov_info)"
    else
      fail "category-ads-all rule-provider missing, empty, or invalid in /providers/rules"
    fi
  else
    fail "category-ads-all rule-provider check failed (HTTP '${_ads_prov_code:-err}', expected 200)"
  fi
  # Live reject proof: doubleclick.net is verified in MetaCubeX category-ads-all
  # (+.doubleclick.net) and must fail immediately before reaching via-proton or via-warp.
  _ads_rc=0
  _ads_http="$(curl -sk -m 5 -o /dev/null -w '%{http_code}' https://doubleclick.net/)" || _ads_rc=$?
  _ads_reject_check "$_ads_rc" "$_ads_http"
else
  # Fail closed when disabled: require HTTP 200 confirming category-ads-all is absent.
  if [ "$_ads_prov_code" = "200" ]; then
    if ADS_CATEGORY="$ADS_CATEGORY" python3 - "$_ads_prov_tmp" <<'PY'
import json, os, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as fh:
        data = json.load(fh)
except (OSError, ValueError):
    raise SystemExit(2)
providers = data.get("providers") if isinstance(data, dict) else None
if not isinstance(providers, dict):
    raise SystemExit(2)
if os.environ["ADS_CATEGORY"] in providers:
    raise SystemExit(1)
PY
    then
      pass "ADS_BLOCK_ENABLED=0: $ADS_CATEGORY rule-provider absent from /providers/rules"
    else
      fail "ADS_BLOCK_ENABLED=0 but $ADS_CATEGORY rule-provider still present or payload invalid"
    fi
  else
    fail "ADS_BLOCK_ENABLED=0: /providers/rules check failed (HTTP '${_ads_prov_code:-err}', expected 200)"
  fi
fi
rm -f "$_ads_prov_tmp"

echo "== IPv6 =="
_fwd6="$(sysctl -n net.ipv6.conf.all.forwarding 2>/dev/null || true)"
if [ "$_fwd6" = "1" ]; then pass "IPv6 forwarding enabled (exit-node transit)"; else fail "IPv6 forwarding disabled (net.ipv6.conf.all.forwarding=${_fwd6:-unreadable})"; fi
# IPv6 default egress follows the same MATCH target as IPv4 for the preset.
_cf6="$(curl -6 -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
case "$PRESET" in
  proton)
    printf '%s\n' "$_cf6" | grep -q '^warp=off' && printf '%s\n' "$_cf6" | grep -q '^loc=US' && pass "IPv6 default egress warp=off loc=US" || fail "IPv6 default egress not Proton US"
    ;;
  *)
    printf '%s\n' "$_cf6" | grep -q '^warp=on' && pass "IPv6 default egress warp=on" || fail "IPv6 default egress broken"
    ;;
esac
_v6only="$(curl -6 -sk -m 20 https://ipv6.icanhazip.com 2>/dev/null || true)"
if printf '%s' "$_v6only" | grep -q ':'; then pass "IPv6-only egress works (icanhazip -> $_v6only)"; else fail "IPv6-only egress failed (got '${_v6only:-empty}')"; fi
CODE6="$(curl -6 -sk -m 15 -o /dev/null -w '%{http_code}' https://gemini.google.com/ 2>/dev/null || echo ERR)"
_google6_via="via-proton"
if [ "$PRESET" = "warp" ]; then _google6_via="via-warp"; fi
case "$CODE6" in 200|301|302) pass "IPv6 Google reachable $_google6_via (HTTP $CODE6)";; *) fail "IPv6 Google check failed (HTTP $CODE6)";; esac
_trace6="$(curl -6 -sk -m 20 https://chatgpt.com/cdn-cgi/trace 2>/dev/null || true)"
# AI IPv6 exit: warp preset must stay on WARP; every other preset expects US.
if [ "$PRESET" = "warp" ]; then
  printf '%s\n' "$_trace6" | grep -q '^warp=on' && pass "IPv6 AI exit warp=on (PRESET=warp)" || fail "IPv6 AI exit not WARP under PRESET=warp"
else
  _loc6="$(printf '%s\n' "$_trace6" | sed -n 's/^loc=//p' | head -1)"
  if [ "$_loc6" = "US" ]; then pass "IPv6 AI exit via-proton (chatgpt.com loc=US)"; else fail "IPv6 AI exit not US (chatgpt.com loc=${_loc6:-unreachable})"; fi
fi
_trace6d="$(curl -sk -m 20 https://chatgpt.com/cdn-cgi/trace 2>/dev/null || true)"
_ip6d="$(printf '%s\n' "$_trace6d" | sed -n 's/^ip=//p' | head -1)"
case "$_ip6d" in
  *:*) pass "AI egress dual-stack, IPv6 ($_ip6d)";;
  *.*.*.*) pass "AI egress dual-stack, IPv4 ($_ip6d)";;
  *) fail "AI egress unreachable (${_ip6d:-empty})";;
esac
_traceD="$(curl -sk -m 20 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
_ipD="$(printf '%s\n' "$_traceD" | sed -n 's/^ip=//p' | head -1)"
case "$_ipD" in
  *:*) pass "default egress dual-stack, IPv6 ($_ipD)";;
  *.*.*.*) pass "default egress dual-stack, IPv4 ($_ipD)";;
  *) fail "default egress unreachable (${_ipD:-empty})";;
esac

echo "== Container transit + UID exclusions =="
rules_now="$(ip rule show)"
if printf '%s' "$rules_now" | grep -qE 'iif (br-|docker0|tailscale0)'; then pass "bridge+tailscale ingress routed to TUN (include-interface)"; else fail "no bridge/tailscale iif rules (transit not captured)"; fi
_u_cf="$(id -u cloudflared 2>/dev/null || echo '')"
# NOTE: reading the live config needs root (mode 600). Without sudo this
# fails closed (FAIL below), by design.
_cfg_uids="$(sudo -n grep -m1 'exclude-uid' /etc/mihomo/config.yaml 2>/dev/null || true)"
if [ -n "$_cfg_uids" ] && [ -n "$_u_cf" ] && printf '%s' "$_cfg_uids" | grep -qw "$_u_cf"; then
  pass "exclude-uid covers cloudflared($_u_cf)"
else
  fail "exclude-uid missing cloudflared UID (config: ${_cfg_uids:-unreadable})"
fi
CNAME="$(docker ps --filter "name=${PROBE_CONTAINER:-parse}" --format '{{.Names}}' 2>/dev/null | head -1)"
if [ -n "$CNAME" ]; then
  _ctrace="$(docker exec "$CNAME" node -e "fetch('http://1.1.1.1/cdn-cgi/trace').then(r=>r.text()).then(t=>console.log(t)).catch(e=>process.exit(3))" 2>/dev/null || true)"
  # Container MATCH follows the preset: proton must show Proton US, others WARP.
  if [ "$PRESET" = "proton" ]; then
    if printf '%s\n' "$_ctrace" | grep -qx 'warp=off' && printf '%s\n' "$_ctrace" | grep -qx 'loc=US'; then
      pass "container egress via Proton US ($CNAME)"
    else
      fail "container egress not Proton US ($CNAME)"
    fi
  else
    if printf '%s\n' "$_ctrace" | grep -qx 'warp=on'; then
      pass "container egress via WARP ($CNAME)"
    else
      fail "container egress not via WARP ($CNAME)"
    fi
  fi
else
  warn "no parse container found for egress test"
fi

echo "== UDP end-to-end (mihomo0 -> via-proton + via-warp) =="
# Probe non-port-53 UDP (SNTP/123) so tun.dns-hijack ([any:53]) cannot
# short-circuit the check with a local fake-IP response.
udp_ntp_probe() {
  local host="$1" label="$2"
  if HOST="$host" python3 -c '
import os, socket
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.settimeout(6.0)
s.sendto(b"\x1b" + b"\x00" * 47, (os.environ["HOST"], 123))
data, _ = s.recvfrom(128)
assert len(data) >= 48
s.close()
' 2>/dev/null; then
    pass "real UDP/123 round-trip via $label ($host)"
  else
    fail "real UDP/123 round-trip failed via $label ($host)"
  fi
}
# UDP labels name the outbound that carries unmatched vs Google destinations.
case "$PRESET" in
  proton)
    udp_ntp_probe "time.cloudflare.com" "via-proton"
    udp_ntp_probe "time.google.com" "via-proton"
    ;;
  warp)
    udp_ntp_probe "time.cloudflare.com" "via-warp"
    udp_ntp_probe "time.google.com" "via-warp"
    ;;
  *)
    udp_ntp_probe "time.cloudflare.com" "via-warp"
    udp_ntp_probe "time.google.com" "via-proton"
    ;;
esac
_jout="$(journalctl -u mihomo --since "5 minutes ago" --no-pager 2>/dev/null || sudo -n journalctl -u mihomo --since "5 minutes ago" --no-pager 2>/dev/null || echo "__JOURNAL_UNREADABLE__")"
if [ "$_jout" = "__JOURNAL_UNREADABLE__" ]; then
  fail "mihomo journal unreadable (cannot verify zero warning/error/fatal)"
elif printf '%s\n' "$_jout" | grep -qE 'level=(warning|error|fatal)'; then
  fail "mihomo journal has warning/error/fatal in last 5m"
else
  pass "mihomo journal clean (no warning/error/fatal in last 5m)"
fi

echo "== cloudflared tunnel =="
if [ "$(systemctl is-active cloudflared.service 2>/dev/null)" = "active" ]; then pass "cloudflared.service active"; else fail "cloudflared.service not active"; fi
if ps -eo user:20=,comm= | awk '$2=="cloudflared"{print $1; exit}' | grep -qx 'cloudflared'; then
  pass "cloudflared running as user cloudflared"
else
  fail "cloudflared not running as user cloudflared"
fi
_cf_ready="$(curl -fsS -m 5 http://127.0.0.1:20241/ready 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("readyConnections",0))' 2>/dev/null || echo 0)"
if [ "$_cf_ready" -ge 1 ] 2>/dev/null; then
  pass "cloudflared readyConnections=$_cf_ready"
else
  fail "cloudflared readyConnections=$_cf_ready (<1)"
fi

echo "== ts-sni-relay (:443) =="
if [ "$(systemctl is-active ts-sni-relay.service 2>/dev/null)" = "active" ]; then pass "ts-sni-relay.service active"; else fail "ts-sni-relay.service not active"; fi
if ps -eo user:20=,args= | awk '/ts-sni-relay\.py/{print $1; exit}' | grep -qx 'ts-relay'; then
  pass "ts-sni-relay running as user ts-relay"
else
  fail "ts-sni-relay not running as user ts-relay"
fi
if curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 'https://controlplane.tailscale.com:443/key?v=130' 2>/dev/null | grep -q 'mkey'; then
  pass "ts-sni-relay allows *.tailscale.com"
else
  fail "ts-sni-relay failed *.tailscale.com passthrough"
fi
if curl -m 5 -sk --resolve example.com:443:127.0.0.1 'https://example.com:443/' >/dev/null 2>&1; then
  fail "ts-sni-relay accepted disallowed SNI example.com"
else
  pass "ts-sni-relay drops disallowed SNI"
fi
if python3 -c 'import socket; s=socket.create_connection(("127.0.0.1",443),timeout=5); s.sendall(b"GET / HTTP/1.1\r\n\r\n"); assert s.recv(1024)==b""; s.close()' 2>/dev/null; then
  pass "ts-sni-relay drops non-TLS garbage with immediate EOF"
else
  fail "ts-sni-relay did not drop non-TLS garbage cleanly"
fi

echo "== SSH / Tailscale / Docker =="
ss -tln 2>/dev/null | grep -qE ':22\s' && pass "sshd listening on :22" || fail "sshd not listening"
ss -tln 2>/dev/null | grep -qE ':443\s' && pass "relay listening on :443" || fail "relay not listening on :443"
tailscale status 2>/dev/null | grep -qi 'exit node' && pass "tailscale offers exit node" || warn "tailscale exit-node offer not found in status text"
if systemctl is-active docker.service >/dev/null 2>&1; then pass "docker active"; else warn "docker not active"; fi

echo
echo "== External inbound (best-effort via check-host.net) =="
# Derive the host's physical inbound IPv4 directly from PHYS_IFACE (or an explicit
# HOST_PUBIP override for NATed hosts). Do NOT query an external IP-echo
# service here: while Mihomo is active that request matches MATCH,via-warp
# and returns the WARP exit IP.
PHYS_IFACE="${PHYS_IFACE:-ens3}"
PUBIP="${HOST_PUBIP:-$(ip -o -4 addr show dev "$PHYS_IFACE" scope global 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1 || true)}"
if [ -n "$PUBIP" ] && ! printf '%s\n' "$PUBIP" | grep -qE '^(10\.|127\.|172\.(1[6-9]|2[0-9]|3[01])\.|192\.168\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.)'; then
  for port in 22 443; do
    RID="$(curl -s -m 20 -H 'Accept: application/json' "https://check-host.net/check-tcp?host=$PUBIP:$port&max_nodes=3" 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("request_id",""))' 2>/dev/null || true)"
    if [ -n "$RID" ]; then
      sleep 12
      RES="$(curl -s -m 20 -H 'Accept: application/json' "https://check-host.net/check-result/$RID" 2>/dev/null || true)"
      if printf '%s' "$RES" | grep -q '"address"'; then pass "external :$port reachable ($PUBIP)"; else warn "external :$port unconfirmed (check-host result: $RES)"; fi
    else
      warn "external :$port check unavailable (check-host.net)"
    fi
  done
else
  warn "could not determine non-private physical IPv4 on $PHYS_IFACE (set HOST_PUBIP=<ip> for NATed hosts)"
fi

if [ "$FAIL" -eq 0 ]; then
  echo "== ALL-CHECKS-PASSED =="
  exit 0
fi
echo "== $FAIL CHECK(S) FAILED =="
exit 1
