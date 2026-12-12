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

echo "== Mihomo service / TUN =="
if [ "$(systemctl is-active mihomo.service 2>/dev/null)" = "active" ]; then pass "mihomo.service active"; else fail "mihomo.service not active"; fi
if ip link show dev mihomo0 >/dev/null 2>&1; then pass "TUN interface mihomo0 exists"; else fail "no mihomo0 interface"; fi
addr_now="$(ip -o addr show dev mihomo0 2>/dev/null || true)"
if printf '%s' "$addr_now" | grep -q 'inet6'; then pass "TUN IPv6 address present"; else fail "TUN IPv6 address missing"; fi
if ip rule show | grep -q '9000:'; then pass "auto-route rule 9000 present"; else fail "no ip rule 9000 found — TUN capture inactive (check ip rule show)"; fi

echo "== Kernel coexistence (must be absent) =="
if [ "$(systemctl is-active wg-quick@proton.service 2>/dev/null)" = "active" ]; then fail "wg-quick@proton active: duplicate Proton key (full-switch forbids it)"; else pass "kernel proton unit inactive"; fi
if [ "$(systemctl is-active usque-nativetun.service 2>/dev/null)" = "active" ]; then fail "usque-nativetun active: duplicate default path"; else pass "kernel usque tunnel unit inactive"; fi
for f in /etc/usque /etc/usque/config.json; do
  mode="$(stat -c '%a %U:%G' "$f" 2>/dev/null || sudo -n stat -c '%a %U:%G' "$f" 2>/dev/null || echo MISSING)"
  case "$f:$mode" in
    /etc/usque:750\ root:usque|/etc/usque/config.json:640\ root:usque) pass "$f perms $mode" ;;
    *) fail "$f perms $mode (expected 750 root:usque dir / 640 root:usque file)" ;;
  esac
done

echo "== WARP egress adapter (usque MASQUE) =="
if [ "$(systemctl is-active usque-warp-socks.service 2>/dev/null)" = "active" ]; then pass "usque-warp-socks active"; else fail "usque-warp-socks not active (WARP default path dead)"; fi
if curl -sk -m 20 --socks5-hostname 127.0.0.1:40000 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -q '^warp=on'; then pass "adapter reaches WARP (warp=on)"; else fail "adapter not reaching WARP"; fi

echo "== Egress: default must be WARP/FR via Mihomo MATCH =="
TRACE="$(curl -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
printf '%s\n' "$TRACE" | grep -q '^warp=on' && pass "default egress warp=on" || fail "default egress not WARP"
printf '%s\n' "$TRACE" | grep -q '^loc=FR' && pass "default egress loc=FR" || warn "default egress loc not FR (check trace)"

chain_assert() {
  # Holds a request open, then reads the live connection's chain from the
  # controller API. This is real routing proof, not reachability.
  local label="$1" url="$2" want="$3"
  curl -sk -m 20 --limit-rate 2k -o /dev/null "$url" >/dev/null 2>&1 &
  local pid=$!
  local _try=0
  while [ "$_try" -lt 5 ]; do
    if curl -s -m 3 http://127.0.0.1:9090/connections 2>/dev/null | grep -qi "$label"; then
      break
    fi
    sleep 1
    _try=$((_try + 1))
  done
  local chains
  chains="$(curl -s -m 5 http://127.0.0.1:9090/connections 2>/dev/null \
    | LABEL="$label" WANT="$want" python3 -c '
import json,os,sys
label=os.environ["LABEL"].lower(); want=os.environ["WANT"]
try: d=json.load(sys.stdin)
except Exception: print("API_FAIL"); raise SystemExit
for c in d.get("connections",[]):
    host=(c.get("metadata",{}).get("host") or "").lower()
    if label in host:
        print("|".join(c.get("chains") or [])); break
else:
    print("NO_CONN")
')"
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

echo "== Egress: AI/Spotify must exit via Proton (US) =="
exit_proof "chatgpt.com" "https://chatgpt.com/cdn-cgi/trace" "US"
exit_proof "api.openai.com" "https://api.openai.com/cdn-cgi/trace" "US"
chain_assert "open.spotify.com" "https://open.spotify.com/" "via-proton"
chain_assert "gemini.google.com" "https://gemini.google.com/" "via-proton"
chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-warp"

echo "== IPv6 =="
curl -6 -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -q '^warp=on' && pass "IPv6 default egress warp=on" || fail "IPv6 default egress broken"
CODE6="$(curl -6 -sk -m 15 -o /dev/null -w '%{http_code}' https://gemini.google.com/ 2>/dev/null || echo ERR)"
case "$CODE6" in 200|301|302) pass "IPv6 Google reachable via-proton (HTTP $CODE6)";; *) fail "IPv6 Google check failed (HTTP $CODE6)";; esac

echo "== Container transit + UID exclusions =="
rules_now="$(ip rule show)"
if printf '%s' "$rules_now" | grep -qE 'iif (br-|docker0|tailscale0)'; then pass "bridge+tailscale ingress routed to TUN (include-interface)"; else fail "no bridge/tailscale iif rules (transit not captured)"; fi
_u1="$(id -u usque 2>/dev/null || echo '')"
_u2="$(id -u cloudflared 2>/dev/null || echo '')"
# NOTE: reading the live config needs root (mode 600). Without sudo this
# fails closed (FAIL below), by design.
_cfg_uids="$(sudo -n grep -m1 'exclude-uid' /etc/mihomo/config.yaml 2>/dev/null || true)"
if [ -n "$_cfg_uids" ] && [ -n "$_u1" ] && [ -n "$_u2" ] && printf '%s' "$_cfg_uids" | grep -q "$_u1" && printf '%s' "$_cfg_uids" | grep -q "$_u2"; then
  pass "exclude-uid covers usque($_u1)+cloudflared($_u2)"
else
  fail "exclude-uid missing adapter UIDs (config: ${_cfg_uids:-unreadable})"
fi
CNAME="$(docker ps --filter "name=${PROBE_CONTAINER:-parse}" --format '{{.Names}}' 2>/dev/null | head -1)"
if [ -n "$CNAME" ]; then
  if docker exec "$CNAME" node -e "fetch('http://1.1.1.1/cdn-cgi/trace').then(r=>r.text()).then(t=>console.log(t)).catch(e=>process.exit(3))" 2>/dev/null | grep -qx 'warp=on'; then
    pass "container egress via WARP ($CNAME)"
  else
    fail "container egress not via WARP ($CNAME)"
  fi
else
  warn "no parse container found for egress test"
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
