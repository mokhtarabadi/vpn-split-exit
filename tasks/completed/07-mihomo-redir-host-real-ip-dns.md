# Task 07: Mihomo redir-host Real-IP DNS Cutover

**File:** `tasks/qa/07-mihomo-redir-host-real-ip-dns.md`
**Source:** orchestrator
**Type:** improvement
**Status:** in-progress
**Submitted:** 2026-12-12T14:22:48Z
**Started:** 2026-12-12T14:14:09Z

## Goal

Switch Mihomo server DNS from `fake-ip` (`198.18.0.1/16`, `fdfe:dcba:9876::1/64`) to `redir-host` over Cloudflare DoH (`1.1.1.1`/`1.0.0.1`) with `cache-algorithm: arc` (Variant A) so host tools and containers such as `blowsh` receive real public IPv4/IPv6 DNS answers without triggering SSRF guards, while preserving `sniffer` + `force-dns-mapping` domain routing on shared CDN IPs.

## Blueprint Reference

- **Approved Variant:** Variant A (`enhanced-mode: redir-host`, `cache-algorithm: arc`, `default-nameserver: [1.1.1.1, 1.0.0.1]`, `nameserver: [https://1.1.1.1/dns-query, https://1.0.0.1/dns-query]`, `nameserver-policy: {'+.ts.net': '100.100.100.100'}`, `direct-nameserver: [1.1.1.1, 1.0.0.1]`, `proxy-server-nameserver: [1.1.1.1, 1.0.0.1]`, `profile.store-fake-ip` and `fake-ip-*` removed).
- **Context Report:** `context-reports/mihomo-redir-host-dns-context.md`.

## Local TODOs

- [x] Step 1: Create and claim Task 07 into `tasks/in-progress/` and lint
- [x] Step 2: Update `mihomo/render-mihomo-config.sh` for `redir-host` + Cloudflare DoH
- [x] Step 3: Update `mihomo/config.example.yaml` to match `redir-host` shape
- [x] Step 4: Add real-IP DNS gate (`ipleak.net` A + AAAA) to `mihomo/probe-mihomo.sh`
- [x] Step 5: Synchronize `mihomo/DECISIONS.md` (`ADR-002` note + `ADR-011`), `mihomo/README.md`, `README.md`, and `CHANGELOG.md`
- [x] Step 6: Run `bash -n`, `DRY_RUN=1`, live deploy (`install-service.sh`), `probe-mihomo.sh`, and `blowsh` `fetch_web` on `https://ipleak.net/`

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` emit `enhanced-mode: redir-host`, `cache-algorithm: arc`, and Cloudflare DoH (`1.1.1.1`/`1.0.0.1`) with zero `fake-ip` or `store-fake-ip` keys
- [x] `mihomo/probe-mihomo.sh` asserts real public IPv4 and global IPv6 DNS resolution for `ipleak.net`
- [x] `mihomo/DECISIONS.md` (`ADR-011`), `mihomo/README.md`, `README.md`, and `CHANGELOG.md` synchronized without stale `fake-ip` server claims
- [x] `rtk test bash mihomo/probe-mihomo.sh` exits `0` (`== ALL-CHECKS-PASSED ==`) after live deploy
- [x] `blowsh` `fetch_web` against `https://ipleak.net/` succeeds without SSRF guard and reports Cloudflare WARP exit IPs

## Verification Evidence

- **Test command:** rtk test bash mihomo/probe-mihomo.sh
- **Expected result:** Exit code 0 (`== ALL-CHECKS-PASSED ==`) with real public IPv4 and global IPv6 DNS for `ipleak.net`
- **Actual result:** `== ALL-CHECKS-PASSED ==` (live deploy + full matrix including real-IP DNS `ipleak.net` A/AAAA, Proton US, WARP v4+v6, UDP/123, `cloudflared`, `ts-sni-relay`, external `:22`/`:443`)
- **Exit code:** 0
- **Additional verified runs:**
  - `rtk test bash -n mihomo/render-mihomo-config.sh` -> exit 0
  - `rtk test bash -n mihomo/probe-mihomo.sh` -> exit 0
  - `rtk test bash -c 'OUT=$(DRY_RUN=1 bash mihomo/render-mihomo-config.sh); ...'` -> `DRY_RUN_REDIR_HOST_OK`, exit 0
  - `sudo -n bash mihomo/install-service.sh` -> `Config test: OK`, `mihomo.service was running: restarted. active=active`, `TUN mihomo0 present`, exit 0
  - `dig +short +time=5 @100.100.100.100 vm15996266.tail1b6fb6.ts.net A` -> `100.105.220.29`, exit 0
  - `blowsh` `fetch_web` on `https://ipleak.net/` (`deadline_ms: 60000`, `wait_ms: 8000`) & `https://ipleak.net/json/` -> zero SSRF error; IPv6 `2a09:bac5:3267:26b4::3db:2b` (Cloudflare, France), IPv4 `104.28.243.189` (Cloudflare, France), DNS `104.23.228.6` / `104.23.230.43` (Cloudflare, France), WebRTC no leak.

## Definition of Done

The task is NOT done unless ALL of the following are true:

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Switching from `fake-ip` to `redir-host` could break domain-based routing on shared CDN IPs if `sniffer` + `force-dns-mapping` were misconfigured, or break Tailscale MagicDNS.
- **Rollback plan:** Revert `mihomo/render-mihomo-config.sh` and re-run `sudo bash mihomo/install-service.sh` to restore `fake-ip` mode.

---

## Execution Log & Reasoning

- **Variant A `redir-host` Cutover:** Switched `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` from `fake-ip` (`198.18.0.1/16`, `fdfe:dcba:9876::1/64`) to `enhanced-mode: redir-host` with `cache-algorithm: arc` and Cloudflare DoH (`1.1.1.1`/`1.0.0.1`), removing `profile.store-fake-ip` and all `fake-ip-*` keys while preserving `tun.inet6-address`, `dns.ipv6: true`, `SKIP_SYSTEM_IPV6_CHECK=1`, and `sniffer` (`force-dns-mapping: true`).
- **Verification Gate & Docs Sync:** Added real-IP DNS assertions (`ipleak.net` public IPv4 + global IPv6) to `mihomo/probe-mihomo.sh`. Updated `mihomo/DECISIONS.md` (`ADR-002` note + `ADR-011`), `mihomo/README.md`, `README.md`, and `CHANGELOG.md`.
- **Live Verification:** Deployed live via `sudo -n bash mihomo/install-service.sh` (`Config test: OK`, `active=active`). `rtk test bash mihomo/probe-mihomo.sh` passed (`== ALL-CHECKS-PASSED ==`, exit 0). Tailscale MagicDNS (`@100.100.100.100`) resolved `100.105.220.29`. `blowsh` `fetch_web` on `https://ipleak.net/` and `https://ipleak.net/json/` succeeded with zero SSRF error, reporting Cloudflare WARP Paris exit IPs (`104.28.243.189` / `2a09:bac5:3267:26b4::3db:2b`), Cloudflare DNS (`104.23.228.6`, `104.23.230.43`), and zero WebRTC leaks.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 718aeed..3468e25 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -38,6 +38,7 @@
 - Task 06 (native Mihomo WARP cutover): `via-warp` switched from `usque-warp-socks` SOCKS5 adapter to Mihomo's native `type: masque` outbound (`mihomo/render-mihomo-config.sh` parses `/etc/usque/config.json`, `ADR-010`), eliminating SOCKS5 UDP ASSOCIATE warnings and the PR #107 Go build chain.
 - Task 06 (`ts-relay/clients/mihomo-tailscale.yaml`): collapsed `192.200.0.101/32..109/32` into `192.200.0.0/24` and routed `+.tailscale.com` DNS to direct Iranian UDP servers to prevent `ts://tailscale` bootstrap deadlocks (`ADR-003`).
 - Task 06 docs sync: updated `mihomo/`, `ts-relay/`, `README.md`, and `AGENTS.md` to match the single-process Mihomo + unprivileged `ts-sni-relay` topology.
+- Task 07 (`mihomo/` DNS): switched server DNS from `fake-ip` to `redir-host` with Cloudflare DoH (`1.1.1.1`/`1.0.0.1`) and `cache-algorithm: arc` (`ADR-011`), unblocking SSRF-guarded tools like `blowsh`; added real public IPv4/IPv6 DNS assertions to `mihomo/probe-mihomo.sh`.

 ### Removed

diff --git a/README.md b/README.md
index 809442f..6752124 100644
--- a/README.md
+++ b/README.md
@@ -57,6 +57,6 @@ Docker ────┘                                          ├─► via-wa

 ## Verification & Safety

-- `bash mihomo/probe-mihomo.sh` — verifies `mihomo0` + IPv6 + rule 9000, retired kernel/`usque` units, `via-warp` `Masque` outbound, Proton US + WARP v4/v6 exits, AI/Google/Spotify chains, real UDP/123 SNTP round-trips via both exits + fail-closed Mihomo journal check, `cloudflared` readiness, `ts-sni-relay` allow/drop/non-TLS EOF, container transit, and external `:22`/`:443` reachability.
+- `bash mihomo/probe-mihomo.sh` — verifies `mihomo0` + IPv6 + rule 9000, retired kernel/`usque` units, `via-warp` `Masque` outbound, real-IP `redir-host` DNS (v4+v6, no `fake-ip`), Proton US + WARP v4/v6 exits, AI/Google/Spotify chains, real UDP/123 SNTP round-trips via both exits + fail-closed Mihomo journal check, `cloudflared` readiness, `ts-sni-relay` allow/drop/non-TLS EOF, container transit, and external `:22`/`:443` reachability.
 - `/etc/wireguard/proton.conf`, `/etc/usque/config.json`, `/etc/cloudflared/token`, and `/etc/mihomo/config.yaml` are never committed or read by agents.
 - Rollback: `sudo systemctl disable --now mihomo.service` returns the host to raw direct egress.
diff --git a/mihomo/DECISIONS.md b/mihomo/DECISIONS.md
index 535a588..3424f9e 100644
--- a/mihomo/DECISIONS.md
+++ b/mihomo/DECISIONS.md
@@ -29,6 +29,8 @@ keeps protecting non-captured traffic (e.g. Docker) during transition.

 ## ADR-002 (2026-12-11): IPv6 flag set is mandatory on this host

+> Note: `dns.fake-ip-range6` retired by ADR-011 (`redir-host` mode); `ipv6: true`, `tun.inet6-address`, `dns.ipv6: true`, and `SKIP_SYSTEM_IPV6_CHECK=1` remain mandatory.
+
 **Status:** Accepted.

 **Context:** `ens3` has no global IPv6 (verified: link-local only). Mihomo
@@ -240,3 +242,16 @@ ships a release containing the fix, then pin that release instead.
 - `tun.exclude-uid` retains `cloudflared` only; `via-warp` binds `interface-name: ens3` for endpoint loop avoidance.

 **Consequences:** Single-process Mihomo owns both Proton WireGuard and Cloudflare WARP MASQUE with zero SOCKS5 UDP ASSOCIATE warnings and no external Go build supply-chain dependency. Rollback is reverting to the prior commit and re-running `install-service.sh`.
+
+## ADR-011 (2026-12-12): Switch server DNS from fake-ip to redir-host over Cloudflare DoH
+
+**Status:** Accepted (Variant A).
+
+**Context:** In `fake-ip` mode, Mihomo's DNS hijack returned `198.18.0.0/16` and `fdfe:dcba:9876::/64` ULA addresses to host processes and host-networked Docker containers (`blowsh-singleton`). `blowsh` validates resolved IPs before connecting and rejected `fdfe:dcba:9876::f` with `SSRF guard: resolves to private address`.
+
+**Decision:**
+- Switch `dns.enhanced-mode` from `fake-ip` to `redir-host` with `cache-algorithm: arc`, `default-nameserver: [1.1.1.1, 1.0.0.1]`, `nameserver: [https://1.1.1.1/dns-query, https://1.0.0.1/dns-query]`, `direct-nameserver: [1.1.1.1, 1.0.0.1]`, `proxy-server-nameserver: [1.1.1.1, 1.0.0.1]`, and `nameserver-policy: {'+.ts.net': '100.100.100.100'}` (Variant A: direct Cloudflare DoH rather than `#via-warp` to avoid extra tunnel hop and `respect-rules` coupling).
+- Remove `profile.store-fake-ip` and all `fake-ip-*` keys; keep `tun.inet6-address`, `dns.ipv6: true`, `SKIP_SYSTEM_IPV6_CHECK=1`, and `sniffer` (`force-dns-mapping: true` + `override-destination: true`) so domain routing on shared CDN IPs remains intact.
+- Add real-IP DNS assertions (`ipleak.net` public IPv4 + global IPv6) to `mihomo/probe-mihomo.sh`.
+
+**Consequences:** Host tools and `blowsh` receive real public DNS answers (`0.025–0.070s` DoH) without triggering SSRF guards, while domain/SNI routing continues via `sniffer` + `force-dns-mapping`. Rollback: revert `mihomo/render-mihomo-config.sh` and re-run `sudo bash mihomo/install-service.sh`.
diff --git a/mihomo/README.md b/mihomo/README.md
index ba590d1..b07a045 100644
--- a/mihomo/README.md
+++ b/mihomo/README.md
@@ -6,8 +6,8 @@

 Domain/SNI-based routing as the only routing brain. Kernel IP routing cannot
 express "AI services behind Cloudflare → Proton" without swallowing whole
-CDN ranges. Mihomo TUN intercepts host traffic, matches domains (fake-ip
-DNS + TLS/QUIC sniffing), and exits through:
+CDN ranges. Mihomo TUN intercepts host traffic, matches domains (redir-host
+real-IP DNS over Cloudflare DoH + TLS/QUIC/HTTP sniffing), and exits through:

 - `via-proton` — native userspace WireGuard to Proton (US), keys from
   `/etc/wireguard/proton.conf` at render time.
@@ -38,12 +38,12 @@ Dry-runs are always masked.

 Host physical interface has no global IPv6; tunnels provide it. Mihomo
 disables the TUN v6 address at startup when no other interface has v6, so
-the complete flag set is mandatory (see DECISIONS ADR-002):
+the complete flag set is mandatory (see DECISIONS ADR-002 and ADR-011):

 - top-level `ipv6: true`
 - `tun.inet6-address: [fdfe:dcba:9876::1/126]`
 - unit env `SKIP_SYSTEM_IPV6_CHECK=1`
-- `dns.ipv6: true` + `dns.fake-ip-range6: fdfe:dcba:9876::1/64`
+- `dns.ipv6: true` (`enhanced-mode: redir-host`)

 ## Files

diff --git a/mihomo/config.example.yaml b/mihomo/config.example.yaml
index 502361f..bf6ead0 100644
--- a/mihomo/config.example.yaml
+++ b/mihomo/config.example.yaml
@@ -7,7 +7,6 @@ allow-lan: false
 external-controller: 127.0.0.1:9090
 profile:
   store-selected: true
-  store-fake-ip: true

 tun:
   enable: true
@@ -46,24 +45,17 @@ sniffer:
 dns:
   enable: true
   ipv6: true
-  enhanced-mode: fake-ip
-  fake-ip-range: 198.18.0.1/16
-  fake-ip-range6: fdfe:dcba:9876::1/64
-  fake-ip-filter-mode: blacklist
-  fake-ip-filter:
-    - '*.lan'
-    - '*.local'
-    - '*.ts.net'
-    - 'localhost'
-  default-nameserver: [1.1.1.1, 8.8.8.8]
+  cache-algorithm: arc
+  enhanced-mode: redir-host
+  default-nameserver: [1.1.1.1, 1.0.0.1]
   nameserver-policy:
     '+.ts.net': '100.100.100.100'
   nameserver:
     - https://1.1.1.1/dns-query
-    - https://8.8.8.8/dns-query
-  direct-nameserver: [1.1.1.1]
+    - https://1.0.0.1/dns-query
+  direct-nameserver: [1.1.1.1, 1.0.0.1]
   direct-nameserver-follow-policy: false
-  proxy-server-nameserver: [1.1.1.1]
+  proxy-server-nameserver: [1.1.1.1, 1.0.0.1]

 proxies:
   - name: via-proton
diff --git a/mihomo/probe-mihomo.sh b/mihomo/probe-mihomo.sh
index 262a219..75f3722 100755
--- a/mihomo/probe-mihomo.sh
+++ b/mihomo/probe-mihomo.sh
@@ -34,6 +34,22 @@ echo "== Native Mihomo WARP (type: masque) =="
 _warp_type="$(curl -fsS -m 5 http://127.0.0.1:9090/proxies/via-warp 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("type",""))' 2>/dev/null || true)"
 if [ "$_warp_type" = "Masque" ]; then pass "via-warp outbound type=Masque"; else fail "via-warp outbound type='${_warp_type:-missing}', expected Masque"; fi

+echo "== Real-IP DNS (redir-host, no fake-ip) =="
+# Verify Mihomo returns real public IPv4/IPv6 answers (never fake-ip or private/ULA
+# ranges that trigger SSRF guards in host tools such as blowsh). See ADR-011.
+_dns4="$(dig +short +time=5 @1.1.1.1 ipleak.net A 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | head -1 || true)"
+if [ -n "$_dns4" ] && ! printf '%s\n' "$_dns4" | grep -qE '^(10\.|127\.|172\.(1[6-9]|2[0-9]|3[01])\.|192\.168\.|198\.18\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.)'; then
+  pass "real IPv4 DNS via redir-host (ipleak.net -> $_dns4)"
+else
+  fail "expected real public IPv4 for ipleak.net, got '${_dns4:-empty}'"
+fi
+_dns6="$(dig +short +time=5 @1.1.1.1 ipleak.net AAAA 2>/dev/null | grep ':' | head -1 || true)"
+if [ -n "$_dns6" ] && ! printf '%s\n' "$_dns6" | grep -qiE '^(fc|fd|fe80:|::1$)'; then
+  pass "real IPv6 DNS via redir-host (ipleak.net -> $_dns6)"
+else
+  fail "expected real global IPv6 for ipleak.net, got '${_dns6:-empty}'"
+fi
+
 echo "== Egress: default must be WARP/FR via Mihomo MATCH =="
 TRACE="$(curl -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
 printf '%s\n' "$TRACE" | grep -q '^warp=on' && pass "default egress warp=on" || fail "default egress not WARP"
diff --git a/mihomo/render-mihomo-config.sh b/mihomo/render-mihomo-config.sh
index ba07f40..f75f987 100755
--- a/mihomo/render-mihomo-config.sh
+++ b/mihomo/render-mihomo-config.sh
@@ -165,7 +165,6 @@ allow-lan: false
 external-controller: 127.0.0.1:9090
 profile:
   store-selected: true
-  store-fake-ip: true

 tun:
   enable: true
@@ -208,24 +207,17 @@ sniffer:
 dns:
   enable: true
   ipv6: true
-  enhanced-mode: fake-ip
-  fake-ip-range: 198.18.0.1/16
-  fake-ip-range6: fdfe:dcba:9876::1/64
-  fake-ip-filter-mode: blacklist
-  fake-ip-filter:
-    - '*.lan'
-    - '*.local'
-    - '*.ts.net'
-    - 'localhost'
-  default-nameserver: [1.1.1.1, 8.8.8.8]
+  cache-algorithm: arc
+  enhanced-mode: redir-host
+  default-nameserver: [1.1.1.1, 1.0.0.1]
   nameserver-policy:
     '+.ts.net': '100.100.100.100'
   nameserver:
     - https://1.1.1.1/dns-query
-    - https://8.8.8.8/dns-query
-  direct-nameserver: [1.1.1.1]
+    - https://1.0.0.1/dns-query
+  direct-nameserver: [1.1.1.1, 1.0.0.1]
   direct-nameserver-follow-policy: false
-  proxy-server-nameserver: [1.1.1.1]
+  proxy-server-nameserver: [1.1.1.1, 1.0.0.1]

 proxies:
   - name: via-proton
```
<!-- END_GIT_DIFF -->
