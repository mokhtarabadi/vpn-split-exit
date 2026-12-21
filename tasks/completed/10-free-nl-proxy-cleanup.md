# Task 10: Switch the free proxy exit to Netherlands and remove US leftovers

**File:** `tasks/completed/10-free-nl-proxy-cleanup.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Submitted:** 2026-12-21T19:43:08Z
**Started:** 2026-12-21T19:41:48Z

## Source Context

## Goal

Point the optional free-proxy exit at the Netherlands clash subscription, accept every proxy type that file publishes, delete the US provider name and cache, and leave Proton WireGuard and WARP MASQUE unchanged.

## Manager's Notes

Cleanup leftovers locally and on the host. Switch the free proxy from US to NL. Use all proxy types the subscription offers. Apply the change and sync the live service. Keep WARP and Proton as they are. No `clash-NL.yaml` exists under `by-country/`; the live file is `output/country/NL/clash-0001.yaml` (ss, vless, vmess, trojan, hysteria2). The sing-box and v2ray files beside it are the same nodes in other client formats.

## Local TODOs

- [x] Retarget the renderer, example, probe, and docs from the US provider to the NL provider
- [x] Remove the old provider cache on install
- [x] Verify a dry-run render and, if root is available, re-render the live service

## Acceptance Criteria

- [x] Default subscription URL is the Netherlands clash file and the provider has no type filter
- [x] Rendered names are `free-nl` and `via-free-nl`; `free-us` and `via-free-us` are absent from the renderer, example, and probe
- [x] `via-proton` stays `type: wireguard` and `via-warp` stays `type: masque`
- [x] Install removes `/etc/mihomo/providers/free-us.yaml` when that leftover exists

## Verification Evidence

Hotfix steps: legacy env and URL guards, cache delete only after a successful restart, probe HTTP 404 and leftover checks, live NL list check. All four steps are done in the repo.

- **Subscription (blowsh, 2026-12-21):** `output/country/NL` contains `clash-0001.yaml` (482785 bytes), `singbox-0001.json`, and `v2ray-base64-0001.txt`. No `clash-0002.yaml` and no other `clash-*.yaml`. `clash-0001.yaml` starts with `proxies:` and is non-empty. Proxy `type` counts: ss 111, vless 694, hysteria2 43, trojan 7, vmess 389. The file also has one `url-test` group and one `select` group. Those are not proxy types.
- **Syntax:** `bash -euo pipefail -c 'bash -n mihomo/render-mihomo-config.sh; bash -n mihomo/install-service.sh; bash -n mihomo/probe-mihomo.sh; echo SYNTAX_OK'` printed `SYNTAX_OK`, exit 0.
- **Render and example:** the PyYAML script printed eight `NEG_OK` lines and `RENDER_AND_EXAMPLE_QA_OK`, exit 0. Default and empty `FREE_NL_URL` both render the NL URL, `via-free-nl`, no filter, Proton `wireguard`, WARP `masque`. `FREE_NL_ENABLED=0` drops the free exit. Legacy `FREE_US_*`, a bad scheme, and whitespace, newline, `#`, or quote in the URL each exit 1.
- **Install order:** `bash -euo pipefail -c 'bash -n mihomo/install-service.sh; echo "INSTALL_SYNTAX_OK"'` printed `INSTALL_SYNTAX_OK`, exit 0. The three-branch check printed `INSTALL_ALL_BRANCHES_OK:reload=84,if=95,elif=104,else=110,fi=125`, exit 0. The active branch deletes the US cache after restart and `systemctl is-active --quiet mihomo`. The enable branch does the same after `systemctl enable --now`. The inactive branch deletes it only inside `if ! systemctl is-active --quiet mihomo`.
- **Leftover scan:** renderer, example, and probe mention `FREE_US` / `free-us` / `via-free-us` only in the rejection and absence checks. Other hits are ADR-012 history, ADR-014 removal text, the changelog, and the install `rm`.
- **Probe harness:** sliced at `echo "== IPv6 =="` so later checks were not run. Printed `PROBE_OFFLINE_QA_OK`, exit 0. Disabled 404 passes. Invalid toggle, legacy env, HTTP 000, HTTP 500, a live `via-free-us`, and a live `free-us` provider each exit 1.
- **mihomo -t (dry run):** `DRY_RUN=1` render into a temp dir, then `mihomo -t -f "$TMPD/config.yaml" -d "$TMPD"`, exit 1. Log: `failed to parse private key` on the dummy MASQUE key. Temp dir removed.
- **Live host:** `sudo bash mihomo/install-service.sh` exit 0. Real-key `mihomo -t` reported config test OK. `mihomo.service` restarted `active=active`. TUN `mihomo0` present. `/etc/mihomo/providers/free-us.yaml` is absent and `free-nl.yaml` is present.
- **Live probe:** `sudo bash mihomo/probe-mihomo.sh` exit 0 and printed `ALL-CHECKS-PASSED`. Controller check: `via-free-nl` HTTP 200, type URLTest, 1244 nodes; `via-free-us` HTTP 404; `/providers/proxies` lists only `default` and `free-nl`.

## Definition of Done

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** The NL list is smaller or slower than the US list, so the url-test pick changes and some sites get a different exit IP. A failed live render aborts before restart.
- **Rollback plan:** Re-render with the previous US URL by setting `FREE_NL_URL` to the old clash-US address, or set `FREE_NL_ENABLED=0` and re-run `sudo bash mihomo/install-service.sh`.

---

## Execution Log & Reasoning

Assumption A1: "all types" means every proxy type inside the Netherlands clash document, with no name or protocol filter. The sing-box JSON and v2ray base64 files next to it repeat the same nodes for other clients, so they are not loaded.

The renderer default is `FREE_NL_URL` pointing at `output/country/NL/clash-0001.yaml`. The group is `via-free-nl`. There is no type filter. `override.skip-cert-verify` stays false. `FREE_US_ENABLED` and `FREE_US_URL` now make the renderer exit 1, and `FREE_NL_URL` must be a plain http(s) URL. `install-service.sh` deletes `/etc/mihomo/providers/free-us.yaml` after a restart or a fresh start once `systemctl is-active --quiet mihomo` succeeds, and also when the service is confirmed inactive. `via-proton` and `via-warp` were not edited.

Live sync ran after approval. Install exit 0 restarted `mihomo` onto `free-nl`. Probe exit 0 printed `ALL-CHECKS-PASSED`. The retired US cache is gone.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 776d3f6..e764f45 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -29,6 +29,7 @@
 - Task 06 (`mihomo/probe-mihomo.sh`): expanded verification matrix with word-boundary `exclude-uid`, `via-warp` `Masque` type check, non-port-53 UDP/123 SNTP round-trip probes over `via-warp` and `via-proton` + fail-closed journal check, `cloudflared` readiness check, and `ts-sni-relay` allow/drop/non-TLS EOF checks.
 - Task 08 (`mihomo/` free-US exit, ADR-012): optional `free-us` proxy-provider + `via-free-us` url-test group (all subscription nodes with override.skip-cert-verify: false and provider health-check) carrying the `category-porn` RULE-SET and BitTorrent signals (`DOMAIN-KEYWORD,torrent`, `DST-PORT,6881-6889`) before `MATCH`; gated by `FREE_US_ENABLED` (default on) / `FREE_US_URL` in the renderer, mirrored in `config.example.yaml`, asserted in `probe-mihomo.sh`.
 - Task 09 (`mihomo/` porn routing gap, ADR-013): explicit `DOMAIN-SUFFIX` overrides for sites missing from the `category-porn` set (`onlyfans.com`, `fansly.com`, `fux.com`) routed via `via-free-us`; documented ECH/DoH sniffing limits (ECH unsniffable → WARP by design; DoH alone does not break routing when SNI is present).
+- Task 10 (`mihomo/` free exit, ADR-014): renamed `free-us` / `via-free-us` to `free-nl` / `via-free-nl` and pointed the provider at `output/country/NL/clash-0001.yaml` with no type filter (ss, vless, vmess, trojan, hysteria2). `FREE_NL_ENABLED` / `FREE_NL_URL` replace the US env gates. The renderer rejects the retired `FREE_US_*` variables and rejects a `FREE_NL_URL` that is not a plain http(s) URL. Install deletes `/etc/mihomo/providers/free-us.yaml` after `mihomo` restarts or starts and is active, or when `mihomo` is confirmed inactive. The probe requires HTTP 404 for a disabled `via-free-nl` group and fails if the retired US group, provider, or cache remains. Proton WireGuard and WARP MASQUE are unchanged.

 ### Changed

diff --git a/mihomo/DECISIONS.md b/mihomo/DECISIONS.md
index 64e43ce..a83b90f 100644
--- a/mihomo/DECISIONS.md
+++ b/mihomo/DECISIONS.md
@@ -280,4 +280,21 @@ ships a release containing the fix, then pin that release instead.
 - No other sniffer config change: `parse-pure-ip`, `force-dns-mapping`, and `override-destination` are already optimal. DoH alone does not break routing because SNI is still present unless ECH is also used.
 - Document the ECH limitation; clients that require porn routing must disable ECH or use non-ECH paths.

-**Consequences:** The three sites now route via `via-free-us`. Future misses can be added as `DOMAIN-SUFFIX` lines. ECH traffic remains WARP-routed by design (unsniffable). Rollback: revert the added lines and re-render.
+**Consequences:** The three sites now route via `via-free-nl` (renamed from `via-free-us` in ADR-014). Future misses can be added as `DOMAIN-SUFFIX` lines. ECH traffic remains WARP-routed by design (unsniffable). Rollback: revert the added lines and re-render.
+
+## ADR-014 (2026-12-21): Free exit moves from the US list to the Netherlands list
+
+**Status:** Accepted (Manager request).
+
+**Context:** `output/by-country/` publishes `clash-US.yaml` and has no Netherlands file. The Netherlands nodes live at `output/country/NL/clash-0001.yaml`. That clash document contains `ss`, `vless`, `vmess`, `trojan`, and `hysteria2`. The sibling sing-box and v2ray files are the same nodes in other client formats. Mihomo's HTTP proxy-provider consumes the clash document. A name filter would drop types, so the provider stays unfiltered. The US names and `/etc/mihomo/providers/free-us.yaml` are leftovers once the URL changes.
+
+**Decision:**
+- Rename the provider to `free-nl`, the group to `via-free-nl`, and the env gates to `FREE_NL_ENABLED` / `FREE_NL_URL`.
+- Default URL is `https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/country/NL/clash-0001.yaml`.
+- Keep `override.skip-cert-verify: false`, the health-check, and no `filter` or `exclude-filter`, so every proxy type in the file stays eligible.
+- `install-service.sh` deletes `/etc/mihomo/providers/free-us.yaml` after `mihomo` restarts or starts and `systemctl is-active --quiet mihomo` succeeds, or immediately when `mihomo` is confirmed inactive.
+- Setting `FREE_US_ENABLED` or `FREE_US_URL` makes the renderer exit 1. `FREE_NL_URL` must be `http://` or `https://` and must not contain whitespace, quotes, `#`, or backslashes.
+- The probe rejects the retired env vars, treats only HTTP 404 as proof that `via-free-nl` is absent when disabled, and fails if `via-free-us`, the `free-us` provider, or the old cache file is still present.
+- `via-proton` (`type: wireguard`) and `via-warp` (`type: masque`) are unchanged.
+
+**Consequences:** Porn-category and torrent-signal traffic egresses through Netherlands free nodes of every type in that clash file. Proton and WARP are untouched. Rollback: set `FREE_NL_URL` back to the US clash URL and re-run install, or set `FREE_NL_ENABLED=0`.
diff --git a/mihomo/README.md b/mihomo/README.md
index 53e3c7c..884c603 100644
--- a/mihomo/README.md
+++ b/mihomo/README.md
@@ -13,9 +13,9 @@ real-IP DNS over Cloudflare DoH + TLS/QUIC/HTTP sniffing), and exits through:
   `/etc/wireguard/proton.conf` at render time.
 - `via-warp` — native Mihomo `type: masque` outbound (443/QUIC), credentials
   from `/etc/usque/config.json` at render time (DECISIONS ADR-010).
-- `via-free-us` — optional third exit (ADR-012): `url-test` group over the
-  `free-us` proxy-provider (public subscription, all nodes with override.skip-cert-verify: false and provider health-check). Carries the porn category and BitTorrent signals. Disabled with
-  `FREE_US_ENABLED=0` at render time.
+- `via-free-nl` — optional third exit (ADR-014): `url-test` group over the
+  `free-nl` proxy-provider (Netherlands clash subscription, every proxy type in that file, `override.skip-cert-verify: false`, provider health-check). Carries the porn category and BitTorrent signals. Disabled with
+  `FREE_NL_ENABLED=0` at render time. `FREE_US_ENABLED` and `FREE_US_URL` are rejected. `FREE_NL_URL` must be an http(s) URL with no whitespace, quotes, `#`, or backslashes. The retired US cache is deleted after `mihomo` restarts or starts cleanly, or immediately when `mihomo` is confirmed inactive.

 Mihomo decides every route and transports both tunnels in one process.

@@ -30,12 +30,12 @@ Mihomo decides every route and transports both tunnels in one process.
 | TCP :443 relay replies | Physical `ens3` | `SRC-PORT,443` rule after the `100.64.0.0/10` tailscale rule, so Tailscale-peer 443 replies stay on `tailscale0` |
 | Tailscale CGNAT + `*.ts.net` | `tailscale0` | dedicated outbound; exit-node transit is **captured** by TUN and routed by the same rules (ADR-006) |
 | Docker containers | via Mihomo rules | bridges in `tun.include-interface`: container egress transits TUN (ADR-008); loopback-bound published ports unaffected |
-| Porn category + BitTorrent signals | Free US via `via-free-us` url-test group | RULE-SET `category-porn` plus explicit `DOMAIN-SUFFIX` overrides for sites missing from the set (`onlyfans.com`, `fansly.com`, `fux.com`); `DOMAIN-KEYWORD,torrent`; `DST-PORT,6881-6889` (tracker/keyword/port signals only — peer traffic on randomized ports is not matched, ADR-012). ECH-encrypted SNI cannot be sniffed by mihomo and falls to `MATCH` (WARP); DoH alone does not break routing when SNI is present |
+| Porn category + BitTorrent signals | Free NL via `via-free-nl` url-test group | RULE-SET `category-porn` plus explicit `DOMAIN-SUFFIX` overrides for sites missing from the set (`onlyfans.com`, `fansly.com`, `fux.com`); `DOMAIN-KEYWORD,torrent`; `DST-PORT,6881-6889` (tracker/keyword/port signals only — peer traffic on randomized ports is not matched, ADR-012/014). ECH-encrypted SNI cannot be sniffed by mihomo and falls to `MATCH` (WARP); DoH alone does not break routing when SNI is present |
 | Everything else | WARP via native MASQUE | `MATCH,via-warp` |

 Both `via-proton` (`type: wireguard`) and `via-warp` (`type: masque`) run
-natively inside Mihomo (ADR-010). The optional `via-free-us` exit is a
-proxy-provider (`free-us`, cached at `./providers/free-us.yaml` under the
+natively inside Mihomo (ADR-010). The optional `via-free-nl` exit is a
+proxy-provider (`free-nl`, cached at `./providers/free-nl.yaml` under the
 Mihomo working directory) fronted by a url-test group; its nodes are
 third-party free endpoints, so routed traffic exposes metadata to those
 operators (ADR-012). Real keys exist only in the root-owned
diff --git a/mihomo/config.example.yaml b/mihomo/config.example.yaml
index 61c8e91..5f0c27e 100644
--- a/mihomo/config.example.yaml
+++ b/mihomo/config.example.yaml
@@ -88,10 +88,10 @@ proxies:
   - {name: via-tailscale, type: direct, interface-name: tailscale0}

 proxy-providers:
-  free-us:
+  free-nl:
     type: http
-    path: ./providers/free-us.yaml
-    url: https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/clash-US.yaml
+    path: ./providers/free-nl.yaml
+    url: https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/country/NL/clash-0001.yaml
     interval: 86400
     proxy: DIRECT
     override:
@@ -104,9 +104,9 @@ proxy-providers:
       lazy: true

 proxy-groups:
-  - name: via-free-us
+  - name: via-free-nl
     type: url-test
-    use: [free-us]
+    use: [free-nl]
     url: https://www.gstatic.com/generate_204
     interval: 300
     tolerance: 50
@@ -175,7 +175,10 @@ rules:
   - RULE-SET,google,via-proton
   - RULE-SET,spotify,via-proton
   - GEOIP,google,via-proton,no-resolve
-  - RULE-SET,category-porn,via-free-us
-  - DOMAIN-KEYWORD,torrent,via-free-us
-  - DST-PORT,6881-6889,via-free-us
+  - RULE-SET,category-porn,via-free-nl
+  - DOMAIN-SUFFIX,onlyfans.com,via-free-nl
+  - DOMAIN-SUFFIX,fansly.com,via-free-nl
+  - DOMAIN-SUFFIX,fux.com,via-free-nl
+  - DOMAIN-KEYWORD,torrent,via-free-nl
+  - DST-PORT,6881-6889,via-free-nl
   - MATCH,via-warp
diff --git a/mihomo/install-service.sh b/mihomo/install-service.sh
index 38109c8..55fa942 100755
--- a/mihomo/install-service.sh
+++ b/mihomo/install-service.sh
@@ -96,9 +96,16 @@ if [ "$(systemctl is-active mihomo.service 2>/dev/null)" = "active" ]; then
   systemctl restart mihomo.service
   sleep 2
   echo "mihomo.service was running: restarted. active=$(systemctl is-active mihomo.service)"
+  # Delete the retired US provider cache only after the replacement config and
+  # unit are active, so a failed install or restart cannot strand the old daemon.
+  systemctl is-active --quiet mihomo
+  rm -f /etc/mihomo/providers/free-us.yaml
   ip -o link show mihomo0 >/dev/null 2>&1 && echo "TUN mihomo0 present" || echo "WARN: mihomo0 absent (journalctl -u mihomo -n 50)"
 elif [ "${ENABLE_MIHOMO:-0}" = "1" ]; then
   systemctl enable --now mihomo.service
+  # Delete the retired US provider cache only after the unit starts cleanly.
+  systemctl is-active --quiet mihomo
+  rm -f /etc/mihomo/providers/free-us.yaml
   echo "mihomo.service enabled and started."
 else
   cat <<'NEXT_STEPS'
@@ -112,4 +119,8 @@ Then enable:
 Rollback at any time:
   sudo systemctl disable --now mihomo.service
 NEXT_STEPS
+  # Service is inactive and not started; confirm no active daemon before cleanup.
+  if ! systemctl is-active --quiet mihomo; then
+    rm -f /etc/mihomo/providers/free-us.yaml
+  fi
 fi
diff --git a/mihomo/probe-mihomo.sh b/mihomo/probe-mihomo.sh
index cb27782..70a39f4 100755
--- a/mihomo/probe-mihomo.sh
+++ b/mihomo/probe-mihomo.sh
@@ -124,29 +124,73 @@ chain_assert "open.spotify.com" "https://open.spotify.com/" "via-proton"
 chain_assert "gemini.google.com" "https://gemini.google.com/" "via-proton"
 chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-warp"

-echo "== Free-US provider exit (porn category, ADR-012) =="
-if [ "${FREE_US_ENABLED:-1}" = "1" ]; then
+echo "== Free-NL provider exit (porn category, ADR-014) =="
+if [ "${FREE_US_ENABLED+x}" = "x" ] || [ "${FREE_US_URL+x}" = "x" ]; then
+  fail "legacy FREE_US_ENABLED/FREE_US_URL set; use FREE_NL_ENABLED/FREE_NL_URL (ADR-014)"
+  exit 1
+fi
+case "${FREE_NL_ENABLED:-1}" in
+  0|1) ;;
+  *) echo "ERROR: FREE_NL_ENABLED must be 0 or 1 (got '${FREE_NL_ENABLED:-}')" >&2; exit 1 ;;
+esac
+if [ "${FREE_NL_ENABLED:-1}" = "1" ]; then
   # Chain proof first: it exercises the lazy url-test group, which only
   # materializes its provider node list after first use since a restart.
-  chain_assert "pornhub.com" "https://www.pornhub.com/" "via-free-us"
+  chain_assert "pornhub.com" "https://www.pornhub.com/" "via-free-nl"
   # The provider node list materializes asynchronously during the first
   # health-check round after the group is exercised; poll a bounded budget.
-  _free_us_state=""
+  _free_nl_state=""
   for _try in $(seq 1 30); do
-    _free_us_state="$(curl -fsS -m 5 http://127.0.0.1:9090/proxies/via-free-us 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); t=d.get("type",""); n=len(d.get("all") or []); print(f"{t}:{n}")' 2>/dev/null || true)"
-    case "$_free_us_state" in URLTest:[1-9]*) break ;; esac
+    _free_nl_state="$(curl -fsS -m 5 http://127.0.0.1:9090/proxies/via-free-nl 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); t=d.get("type",""); n=len(d.get("all") or []); print(f"{t}:{n}")' 2>/dev/null || true)"
+    case "$_free_nl_state" in URLTest:[1-9]*) break ;; esac
     sleep 2
   done
-  case "$_free_us_state" in
-    URLTest:[1-9]*) pass "via-free-us group active ($_free_us_state nodes)" ;;
-    *) fail "via-free-us group missing or empty (state='${_free_us_state:-missing}', expected URLTest:>0)" ;;
+  case "$_free_nl_state" in
+    URLTest:[1-9]*) pass "via-free-nl group active ($_free_nl_state nodes)" ;;
+    *) fail "via-free-nl group missing or empty (state='${_free_nl_state:-missing}', expected URLTest:>0)" ;;
   esac
 else
-  if curl -fsS -m 5 http://127.0.0.1:9090/proxies/via-free-us >/dev/null 2>&1; then
-    fail "FREE_US_ENABLED=0 but via-free-us group still present in live config"
+  # Fail closed: only HTTP 404 proves absence. Timeouts, 000, or 5xx must fail.
+  _free_nl_code="$(curl -sS -o /dev/null -w '%{http_code}' -m 5 http://127.0.0.1:9090/proxies/via-free-nl || true)"
+  case "$_free_nl_code" in
+    404) pass "FREE_NL_ENABLED=0: via-free-nl group absent (HTTP 404)" ;;
+    200) fail "FREE_NL_ENABLED=0 but via-free-nl group still present in live config (HTTP 200)" ;;
+    *) fail "FREE_NL_ENABLED=0: unexpected controller response for via-free-nl (HTTP '${_free_nl_code:-err}')" ;;
+  esac
+fi
+# Verify retired US leftovers are absent regardless of FREE_NL_ENABLED (ADR-014).
+_free_us_proxy_code="$(curl -sS -o /dev/null -w '%{http_code}' -m 5 http://127.0.0.1:9090/proxies/via-free-us || true)"
+case "$_free_us_proxy_code" in
+  404) pass "retired via-free-us group absent (HTTP 404)" ;;
+  *) fail "retired via-free-us group check failed (HTTP '${_free_us_proxy_code:-err}', expected 404)" ;;
+esac
+_free_us_prov_tmp="$(mktemp)"
+_free_us_prov_code="$(curl -sS -o "$_free_us_prov_tmp" -w '%{http_code}' -m 5 http://127.0.0.1:9090/providers/proxies || true)"
+if [ "$_free_us_prov_code" = "200" ]; then
+  if python3 - "$_free_us_prov_tmp" <<'PY'
+import json, sys
+with open(sys.argv[1], "r", encoding="utf-8") as fh:
+    providers = json.load(fh).get("providers")
+if not isinstance(providers, dict):
+    raise SystemExit(2)
+if "free-us" in providers:
+    raise SystemExit(1)
+PY
+  then
+    pass "retired free-us provider absent from /providers/proxies"
   else
-    pass "FREE_US_ENABLED=0: via-free-us group absent as expected"
+    fail "retired free-us provider still present or /providers/proxies payload invalid"
   fi
+else
+  fail "retired free-us provider check failed (HTTP '${_free_us_prov_code:-err}', expected 200)"
+fi
+rm -f "$_free_us_prov_tmp"
+if [ -e /etc/mihomo/providers/free-us.yaml ] || [ -L /etc/mihomo/providers/free-us.yaml ]; then
+  fail "retired cache /etc/mihomo/providers/free-us.yaml still exists"
+elif [ "$(id -u)" -ne 0 ] && [ ! -x /etc/mihomo/providers ]; then
+  fail "cannot verify /etc/mihomo/providers/free-us.yaml absence without root/execute access"
+else
+  pass "retired cache /etc/mihomo/providers/free-us.yaml absent"
 fi

 echo "== IPv6 =="
diff --git a/mihomo/render-mihomo-config.sh b/mihomo/render-mihomo-config.sh
index bb90af9..dc58ef5 100755
--- a/mihomo/render-mihomo-config.sh
+++ b/mihomo/render-mihomo-config.sh
@@ -21,13 +21,32 @@ AUTO_REDIRECT="${AUTO_REDIRECT:-false}"
 STRICT_ROUTE="${STRICT_ROUTE:-false}"
 PROTON_CONF="${PROTON_CONF:-/etc/wireguard/proton.conf}"
 USQUE_CONF="${USQUE_CONF:-/etc/usque/config.json}"
-# Optional third exit (ADR-012): free-US subscription provider for the porn
-# category + BitTorrent signals. FREE_US_ENABLED=0 drops every free-us block.
-FREE_US_ENABLED="${FREE_US_ENABLED:-1}"
-FREE_US_URL="${FREE_US_URL:-https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/by-country/clash-US.yaml}"
-case "$FREE_US_ENABLED" in
+# Optional third exit (ADR-014): Netherlands clash subscription for the porn
+# category + BitTorrent signals. No type filter: every proxy in that file is
+# eligible. FREE_NL_ENABLED=0 drops every free-nl block.
+FREE_NL_ENABLED="${FREE_NL_ENABLED:-1}"
+FREE_NL_URL="${FREE_NL_URL:-https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/country/NL/clash-0001.yaml}"
+case "$FREE_NL_ENABLED" in
   0|1) ;;
-  *) echo "ERROR: FREE_US_ENABLED must be 0 or 1 (got '$FREE_US_ENABLED')" >&2; exit 1 ;;
+  *) echo "ERROR: FREE_NL_ENABLED must be 0 or 1 (got '$FREE_NL_ENABLED')" >&2; exit 1 ;;
+esac
+# Reject retired US env gates (ADR-014) so callers cannot silently fail open
+# to the Netherlands free exit when trying to disable or override the old exit.
+if [ "${FREE_US_ENABLED+x}" = "x" ] || [ "${FREE_US_URL+x}" = "x" ]; then
+  echo "ERROR: FREE_US_ENABLED and FREE_US_URL were replaced by FREE_NL_ENABLED and FREE_NL_URL (ADR-014)" >&2
+  exit 1
+fi
+# Validate FREE_NL_URL before unquoted YAML interpolation to block scheme errors
+# and YAML key/comment injection (including newlines caught by [[:space:]]).
+case "$FREE_NL_URL" in
+  http://*|https://*) ;;
+  *) echo "ERROR: FREE_NL_URL must start with http:// or https:// (got '$FREE_NL_URL')" >&2; exit 1 ;;
+esac
+case "$FREE_NL_URL" in
+  *[[:space:]\"\'#\\]*)
+    echo "ERROR: FREE_NL_URL must not contain whitespace, quotes, '#', or backslashes" >&2
+    exit 1
+    ;;
 esac
 DUMMY_KEY="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
 P_PRIV="$DUMMY_KEY"
@@ -164,17 +183,18 @@ emit_config() {
     echo "ERROR: WARP MASQUE keys not readable from $USQUE_CONF (real render requires them; dummy fallback is preview-only)" >&2
     exit 1
   fi
-  # ADR-012 optional free-US exit: provider + url-test group, porn rule
-  # provider, and torrent-signal rules. Empty when FREE_US_ENABLED=0 so the
-  # heredoc below expands to the pre-existing shape.
-  local free_us_block="" free_us_porn_block="" free_us_rules_block=""
-  if [ "$FREE_US_ENABLED" = "1" ]; then
-    free_us_block="$(cat <<FREE_US_EOF
+  # ADR-014 optional free-NL exit: provider + url-test group, porn rule
+  # provider, and torrent-signal rules. Empty when FREE_NL_ENABLED=0 so the
+  # heredoc below expands to the pre-existing shape. No filter: ss, vless,
+  # vmess, trojan, and hysteria2 in the clash file all stay eligible.
+  local free_nl_block="" free_nl_porn_block="" free_nl_rules_block=""
+  if [ "$FREE_NL_ENABLED" = "1" ]; then
+    free_nl_block="$(cat <<FREE_NL_EOF
 proxy-providers:
-  free-us:
+  free-nl:
     type: http
-    path: ./providers/free-us.yaml
-    url: $FREE_US_URL
+    path: ./providers/free-nl.yaml
+    url: $FREE_NL_URL
     interval: 86400
     proxy: DIRECT
     override:
@@ -187,16 +207,16 @@ proxy-providers:
       lazy: true

 proxy-groups:
-  - name: via-free-us
+  - name: via-free-nl
     type: url-test
-    use: [free-us]
+    use: [free-nl]
     url: https://www.gstatic.com/generate_204
     interval: 300
     tolerance: 50
     lazy: true
-FREE_US_EOF
+FREE_NL_EOF
 )"
-    free_us_porn_block="$(cat <<FREE_PORN_EOF
+    free_nl_porn_block="$(cat <<FREE_PORN_EOF
   category-porn:
     type: http
     behavior: domain
@@ -207,12 +227,12 @@ FREE_US_EOF
     url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-porn.mrs
 FREE_PORN_EOF
 )"
-    free_us_rules_block='  - RULE-SET,category-porn,via-free-us
-  - DOMAIN-SUFFIX,onlyfans.com,via-free-us
-  - DOMAIN-SUFFIX,fansly.com,via-free-us
-  - DOMAIN-SUFFIX,fux.com,via-free-us
-  - DOMAIN-KEYWORD,torrent,via-free-us
-  - DST-PORT,6881-6889,via-free-us'
+    free_nl_rules_block='  - RULE-SET,category-porn,via-free-nl
+  - DOMAIN-SUFFIX,onlyfans.com,via-free-nl
+  - DOMAIN-SUFFIX,fansly.com,via-free-nl
+  - DOMAIN-SUFFIX,fux.com,via-free-nl
+  - DOMAIN-KEYWORD,torrent,via-free-nl
+  - DST-PORT,6881-6889,via-free-nl'
   fi
 cat <<YAML_EOF
 # Generated by render-mihomo-config.sh — full-switch (secrets only in root-owned real render; DRY_RUN masked).
@@ -307,7 +327,7 @@ proxies:
     ip-version: dual
   - {name: via-physical, type: direct, interface-name: $PHYS_IFACE}
   - {name: via-tailscale, type: direct, interface-name: $TS_IFACE}
-$free_us_block
+$free_nl_block
 rule-providers:
   openai:
     type: http
@@ -341,7 +361,7 @@ rule-providers:
     proxy: DIRECT
     path: ./rules/spotify.mrs
     url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/spotify.mrs
-$free_us_porn_block
+$free_nl_porn_block
 rules:
   - SRC-PORT,22,via-physical
   - DOMAIN-SUFFIX,ts.net,via-tailscale
@@ -363,7 +383,7 @@ rules:
   - RULE-SET,google,via-proton
   - RULE-SET,spotify,via-proton
   - GEOIP,google,via-proton,no-resolve
-$free_us_rules_block
+$free_nl_rules_block
   - MATCH,via-warp
 YAML_EOF
 }
```
<!-- END_GIT_DIFF -->
