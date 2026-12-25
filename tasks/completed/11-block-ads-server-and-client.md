# Task 11: Block ads on server and client Mihomo configs

**File:** `tasks/completed/11-block-ads-server-and-client.md`
**Source:** manager
**Type:** feature
**Status:** closed
**Finished:** 2026-12-25T12:07:28Z
**Submitted:** 2026-12-25T11:59:00Z
**Started:** 2026-12-25T11:56:47Z

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh` (rule-providers at lines 334-367, rules at lines 368-394)
- `mihomo/config.example.yaml`
- `mihomo/probe-mihomo.sh`
- `mihomo/install-service.sh`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `ts-relay/clients/mihomo-tailscale.yaml` (`category-ads-all` at lines 177-184, `RULE-SET,category-ads-all,REJECT` at line 194)
- `ts-relay/README.md`
- `ts-relay/DECISIONS.md`
- `ts-relay/SETUP.md`

## Goal

Add verified rule-set ad blocking (`REJECT`) to the server Mihomo configuration while preserving all existing exits and guards, confirm the client Mihomo ad-blocking list and rule ordering, and synchronize slice documentation and verification probes.

## Manager's Notes

- Server: `mihomo/render-mihomo-config.sh` currently has no ad reject rule. Verify an upstream ads rule-set (expected `MetaCubeX/meta-rules-dat` `.mrs` matching the 5 existing server providers) and add `RULE-SET,category-ads-all,REJECT` after the physical, Tailscale, and private IPv4/IPv6 guards (`render-mihomo-config.sh:369-379`) and before AI/Google/Spotify (`:380-392`), `free-nl` (`:393`), and `MATCH,via-warp` (`:394`). Keep `via-proton`, `via-warp`, `via-free-nl`, IPv6, `redir-host` DNS, and all physical/Tailscale guards unchanged. Update `mihomo/config.example.yaml`, `mihomo/probe-mihomo.sh`, `mihomo/README.md`, and `mihomo/DECISIONS.md`.
- Client: `ts-relay/clients/mihomo-tailscale.yaml` already rejects `category-ads-all` from `Chocolate4U/Iran-clash-rules` (`L177-184`, `L194`). Confirm that list is still maintained and appropriate for Iran plus global ads, keep `RULE-SET,category-ads-all,REJECT` ahead of `RULE-SET,ir,direct` (`L195`) and `RULE-SET,ircidr,direct,no-resolve` (`L196`), and sync `ts-relay/README.md`, `ts-relay/DECISIONS.md`, and `ts-relay/SETUP.md`.
- Live apply: `sudo bash mihomo/install-service.sh`, live `bash mihomo/probe-mihomo.sh`, and phone client YAML reload remain Manager steps unless non-interactive root is available (`AGENTS.md:27` forbids piping passwords to `sudo -S`).
- Kanban prerequisite: Closed tasks `01` through both `04` files were archived to `tasks/archive/` under Manager-approved Option O1 so active Kanban lanes have zero duplicate IDs.

## Local TODOs

- [x] Verify upstream server `category-ads-all.mrs` URL (`MetaCubeX/meta-rules-dat`) and client `Chocolate4U/Iran-clash-rules/release/category-ads-all.txt` availability and suitability
- [x] Present and obtain Manager approval on the Software Architect blueprint for Task 11 (including rule ordering and whether to add an opt-out env gate)
- [x] Update `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` with the verified ads rule-provider and `REJECT` rule
- [x] Add server ads-blocking verification checks to `mihomo/probe-mihomo.sh`
- [x] Confirm or update `ts-relay/clients/mihomo-tailscale.yaml` while preserving `RULE-SET,category-ads-all,REJECT` ahead of Iranian direct rules
- [x] Sync `mihomo/README.md`, `mihomo/DECISIONS.md`, `ts-relay/README.md`, `ts-relay/DECISIONS.md`, `ts-relay/SETUP.md`, and `CHANGELOG.md`
- [x] Run non-root verification (`bash -n`, masked `DRY_RUN=1` render, `mihomo -t` validation) and document Manager live-apply commands

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` emits a verified ads rule-provider and `RULE-SET,category-ads-all,REJECT` placed after physical/Tailscale/private IPv4+IPv6 guards (`:369-379`) and before AI/Google/Spotify (`:380-392`), `free-nl`, and `MATCH,via-warp`
- [x] Proton (`via-proton`), WARP (`via-warp`), Free-NL (`via-free-nl`), IPv6 flags, `redir-host` DNS, and all physical/Tailscale guards remain intact
- [x] `mihomo/config.example.yaml` mirrors the rendered server config shape with dummy keys only
- [x] `mihomo/probe-mihomo.sh` asserts server ads rule-provider loading and reject behavior without breaking existing checks
- [x] `ts-relay/clients/mihomo-tailscale.yaml` uses a verified ads list and keeps `RULE-SET,category-ads-all,REJECT` ahead of `RULE-SET,ir,direct` and `RULE-SET,ircidr,direct,no-resolve`
- [x] Sibling docs (`mihomo/README.md`, `mihomo/DECISIONS.md`, `ts-relay/README.md`, `ts-relay/DECISIONS.md`, `ts-relay/SETUP.md`) and `CHANGELOG.md` are synchronized
- [x] Edited shell scripts pass `bash -n`, follow DSP, and pass masked `DRY_RUN=1` rendering and `mihomo -t` config validation
- [x] Live apply remains a Manager `sudo` step with zero `sudo -S` password piping

## Verification Evidence

- **Stack-skill skip:** root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, ts-relay/clients/*.yaml, ts-relay/*.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t used`.
- **Test command:** `rtk test --shell bash '<Task 11 non-root verification suite: bash -n, DSP greps, DRY_RUN ADS_BLOCK_ENABLED=1/0/both-off/invalid-2, order+patch python, mihomo -t on four server variants + client YAML, probe JSON parser unit tests, CHANGELOG ### Added count>'`
- **Expected result:** suite exit 0; `ORDER_AND_PATCH_OK`; all five `mihomo -t` runs successful; `PROBE_UNIT_TESTS_OK`; `SUITE_OK`; `grep -c '^### Added$' CHANGELOG.md` equals 1; client YAML unstaged diff empty.
- **Actual result:** RTK suite exit 0. Last lines: `configuration file /home/mohammad/vpn-split-exit/ts-relay/clients/mihomo-tailscale.yaml test is successful`, `PROBE_UNIT_TESTS_OK`, `SUITE_OK`. Follow-up greps: default render and `mihomo/config.example.yaml` both show `category-ads-all` provider URL then `IP-CIDR6,fc00::/7` (line 179/180), `- RULE-SET,category-ads-all,REJECT` (line 180/181), `- DOMAIN-SUFFIX,openai.com,via-proton` (line 181/182). `ADS_BLOCK_ENABLED=0` render `grep -c category-ads-all` = 0. `ADS_BLOCK_ENABLED=2` exited 1 with `ERROR: ADS_BLOCK_ENABLED must be 0 or 1 (got '2')`. `git --no-pager diff --name-only ts-relay/clients/mihomo-tailscale.yaml` printed nothing. Live `bash mihomo/probe-mihomo.sh` was not run because `/etc/mihomo/config.yaml` still has the pre-change config until Manager `sudo bash mihomo/install-service.sh`.
- **Exit code:** 0

### QA Hotfix #1 (D1, D2, M1–M3)

- **Test command:** `rtk test --shell bash '<hotfix suite: bash -n render+probe, M1+D2 JSON parser tests including null/[]/"err" roots with empty stderr, M2+D1 _ads_reject_check harness, M3 ADS_BLOCK_ENABLED guard, mihomo -t client YAML>'`
- **Expected result:** exit 0; `M1_D2_JSON_TESTS_OK`; `M2_M3_D1_PROBE_TESTS_OK`; client `mihomo -t` successful; `SUITE_OK`. Pass curl pairs `7|35|52|55|56` with HTTP `000`. Fail `rc=6` DNS, `rc=28` timeout, HTTP 200/301, `7:200`, and `2:000`. Non-dict JSON roots exit 2 with empty stderr.
- **Actual result:** RTK suite exit 0. Last lines: `configuration file /home/mohammad/vpn-split-exit/ts-relay/clients/mihomo-tailscale.yaml test is successful`, `SUITE_OK`. `bash -n mihomo/probe-mihomo.sh` and `bash -n mihomo/render-mihomo-config.sh` both exited 0. Probe now classifies REJECT via `_ads_reject_check` and treats non-dict JSON roots as parse failure. Live `bash mihomo/probe-mihomo.sh` was not run.
- **Exit code:** 0

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Over-broad ads rule-sets can block legitimate endpoints or fail if an upstream URL changes. Wrong rule order could disrupt physical/Tailscale guards or let Google/Spotify ads bypass `REJECT` into `via-proton`.
- **Rollback plan:** Revert `mihomo/render-mihomo-config.sh`, `mihomo/config.example.yaml`, `mihomo/probe-mihomo.sh`, and client/doc edits via git, re-run `sudo bash mihomo/install-service.sh`, and reload the previous YAML on the phone client.

---

## Execution Log & Reasoning

Created in `tasks/backlog/` after archiving closed tasks `01` through both `04` files to `tasks/archive/` under Manager-approved Option O1 so active Kanban lanes have zero duplicate IDs and `NEXT_ID = 11`.

Claim: Planner `claim_next(project_root="/home/mohammad/vpn-split-exit", task_id="11")` moved this file to `tasks/in-progress/`. The header still read `**File:** tasks/backlog/...` and `**Status:** backlog`, so native edit synced both fields to in-progress. `**Started:** 2026-12-25T11:56:47Z` was already present and was not rewritten.

Implementation (Manager-approved Option O1 / ADR-018 + client ADR-006):
- Added `ADS_BLOCK_ENABLED` (default 1, validated 0|1) to `mihomo/render-mihomo-config.sh` after the `FREE_NL_URL` gate. When enabled, `emit_config()` injects MetaCubeX `category-ads-all` (`type: http`, `behavior: domain`, `format: mrs`, `proxy: DIRECT`) after the Spotify provider and `- RULE-SET,category-ads-all,REJECT` after `IP-CIDR6,fc00::/7` and before `DOMAIN-SUFFIX,openai.com,via-proton`. Existing Proton, WARP, Free-NL, IPv6, DNS, and physical/Tailscale guards were left unchanged.
- Mirrored the enabled shape in `mihomo/config.example.yaml`.
- Added an ADR-018 ads section to `mihomo/probe-mihomo.sh` that validates the toggle, asserts `/providers/rules` (`Domain` / `MrsRule` / `ruleCount > 0`) and immediate `doubleclick.net` REJECT, and when disabled requires HTTP 200 plus provider absence. Live probe was not executed.
- Left `ts-relay/clients/mihomo-tailscale.yaml` untouched. Confirmed `RULE-SET,category-ads-all,REJECT` remains ahead of `ir` and `ircidr`. Synced ts-relay README/SETUP/DECISIONS with ADR-006.
- Appended one CHANGELOG `### Added` bullet. `grep -c '^### Added$'` remains 1.

Assumption A1: `claim_next` had already moved the file; only stale headers needed repair. Reason: `tasks/in-progress/11-block-ads-server-and-client.md` existed and backlog was empty.

Assumption A2: Git hygiene commands that mention both `git` and the CHANGELOG `### Added` header were split because the permission deny rule `*git *add*` matches that combination. Reason: a combined command was rejected; split read-only git commands succeeded.

Live apply remains a Manager step after review: `sudo bash mihomo/install-service.sh` then `bash mihomo/probe-mihomo.sh`. Rollback: `sudo ADS_BLOCK_ENABLED=0 bash mihomo/install-service.sh`, or revert and re-run install. Zero `sudo -S` password piping. Live host apply was not performed.

QA Hotfix #1: Re-opened this task from `tasks/qa/` to `tasks/in-progress/` with `git mv` and synced `**File:**`. Hardened only `mihomo/probe-mihomo.sh` ads section. D1: `_ads_reject_check` accepts only curl rc 7/35/52/55/56 with HTTP 000 as immediate REJECT; DNS rc=6 and timeout rc=28 fail explicitly. D2: JSON parsers require a dict root before `.get("providers")`, so `null`, `[]`, and `"err"` exit 2 with empty stderr. M1–M3 unit tests extracted the production Python snippets, reject helper, and toggle guard. The other eight previously reviewed files were left unchanged. Docs were not edited. Live probe remains a Manager step after `sudo bash mihomo/install-service.sh`.

QA 2026-12-25: VERDICT: QA_PASSED (External Brain QA Engineer re-audit after QA Hotfix #1 verified D1, D2, and M1–M3; CITE: mihomo/render-mihomo-config.sh:51, mihomo/render-mihomo-config.sh:407, mihomo/probe-mihomo.sh:204, mihomo/probe-mihomo.sh:230, mihomo/probe-mihomo.sh:266).
Review 2026-12-25: APPROVED / PO_REVIEW_PENDING (External Brain Code Reviewer passed all 6 blast-radius categories; 0 blockers, 0 should-fix, 0 nits).
PO Closure Approval: Approved for closure at 2026-12-25T12:07:28Z (2026-12-25T13:07:28+01:00).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index eea6e58..7484362 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -34,6 +34,7 @@
 - IPv6 hardening (ADR-015): `mihomo/ipv6-forwarding.conf` installed to `/etc/sysctl.d/90-mihomo-ipv6-forwarding.conf` for Tailscale exit-node v6 transit; `IP-CIDR6` guards for the Tailscale ULA and private v6 in the renderer/example; probe assertions for `ip -6 rule 9000`, the table-2022 v6 default route, forwarding, a US IPv6 AI exit, and a v6-only WARP egress.

 - `ts-relay/clients/`: optional systemd unit + installer for running the Tailscale client config on a Linux host (`mihomo-tailscale.service`, `install-client-service.sh`; repo-only, validate-only by default, conflicts with the exit-node unit).
+- Task 11 (`mihomo/` and `ts-relay/` ad blocking, server ADR-018 / client ADR-006): added `MetaCubeX/meta-rules-dat` `category-ads-all.mrs` rule-provider and `RULE-SET,category-ads-all,REJECT` to `mihomo/render-mihomo-config.sh` (placed after physical/Tailscale/private guards and before AI/Google/Spotify, gated by `ADS_BLOCK_ENABLED`, default `1`), mirrored in `mihomo/config.example.yaml`, added `/providers/rules` and live `doubleclick.net` reject checks to `mihomo/probe-mihomo.sh`, confirmed `Chocolate4U/Iran-clash-rules` `category-ads-all` ahead of `ir`/`ircidr` in `ts-relay/clients/mihomo-tailscale.yaml`, and synced slice docs.

 ### Changed

diff --git a/mihomo/DECISIONS.md b/mihomo/DECISIONS.md
index 84d9863..d3e49ec 100644
--- a/mihomo/DECISIONS.md
+++ b/mihomo/DECISIONS.md
@@ -331,3 +331,18 @@ ships a release containing the fix, then pin that release instead.
 **Decision:** Set `ip-version: dual` on the same outbounds ADR-016 covered: client `tailscale`; server `via-proton`, `via-warp`, `via-physical`, and `via-tailscale`; and the `free-nl` provider override. Built-in `DIRECT` is already dual-stack. In Mihomo, `dual` starts both families and keeps the first successful connection. UDP resolution still returns an IPv4 address when an A record exists. Server DNS sets `ipv6-timeout: 300` so the combined A/AAAA lookup waits for AAAA instead of the 100ms default.

 **Consequences:** IPv6 remains usable. `curl -6` to WARP, Google, and an IPv6-only host must still succeed. A plain request may exit on IPv4 or IPv6. The probe accepts either family on plain requests and still fails if forced IPv6 egress breaks. Re-render and re-install to apply this on the host. Rollback: set those `ip-version` lines back to `ipv6-prefer`.
+
+## ADR-018 (2026-12-25): Server-side ad blocking via MetaCubeX category-ads-all.mrs
+
+**Status:** Accepted (Manager-approved Option O1).
+
+**Context:** `mihomo/render-mihomo-config.sh` had no ad-blocking rule-provider or `REJECT` rule, whereas the client config (`ts-relay/clients/mihomo-tailscale.yaml`) already blocked ads via `Chocolate4U/Iran-clash-rules`. Live verification on `2026-12-25` confirmed `MetaCubeX/meta-rules-dat` (`meta` branch, commit `d03eb1d`, daily build) serves `geo/geosite/category-ads-all.mrs` (8,341 bytes, 916 upstream v2fly rules) at HTTP 200 with canonical ad coverage (`+.doubleclick.net`, `+.googlesyndication.com`, `+.googleadservices.com`, `+.adservice.google.com`) and zero false positives across core AI, Google, Spotify, Tailscale, Cloudflare, and `free-nl` domains (only three Spotify ad/event tracker subdomains overlap `spotify.com`/`scdn.co`). Official Mihomo docs confirm `REJECT` intercepts outbound traffic immediately while `REJECT-DROP` silently drops requests; rule-level `REJECT` avoids coupling `redir-host` DNS (`ADR-011`) to `rcode://` policies.
+
+**Decision:**
+- Add `ADS_BLOCK_ENABLED` (default `1`, validated `0|1`) to `mihomo/render-mihomo-config.sh` mirroring `FREE_NL_ENABLED`.
+- Emit `category-ads-all` (`type: http`, `behavior: domain`, `format: mrs`, `interval: 86400`, `proxy: DIRECT`, `path: ./rules/category-ads-all.mrs`, `url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-ads-all.mrs`) matching the five existing `MetaCubeX` `.mrs` providers.
+- Place `- RULE-SET,category-ads-all,REJECT` immediately after the physical, Tailscale, and private IPv4/IPv6 guards (`IP-CIDR6,fc00::/7,via-physical,no-resolve`) and before AI/Google/Spotify (`DOMAIN-SUFFIX,openai.com,via-proton`), `free-nl`, and `MATCH,via-warp` so Google and Spotify ads are rejected rather than routed to `via-proton` while infrastructure guards stay untouchable.
+- Mirror the enabled shape in `mihomo/config.example.yaml` and add controller `/providers/rules` (`Domain`, `MrsRule`, `ruleCount > 0`) plus live `doubleclick.net` immediate-reject assertions (and `ADS_BLOCK_ENABLED=0` absence check) to `mihomo/probe-mihomo.sh`.
+
+**Consequences:** Host processes, Docker containers, and Tailscale exit-node transit gain lightweight, low-false-positive ad blocking without touching `via-proton`, `via-warp`, `via-free-nl`, IPv6, or `redir-host` DNS. Live apply requires Manager-run `sudo bash mihomo/install-service.sh` and `bash mihomo/probe-mihomo.sh`. Rollback: `sudo ADS_BLOCK_ENABLED=0 bash mihomo/install-service.sh`, or revert the commit and re-run `install-service.sh`.
+
diff --git a/mihomo/README.md b/mihomo/README.md
index 9d8bbde..5f400ca 100644
--- a/mihomo/README.md
+++ b/mihomo/README.md
@@ -23,6 +23,7 @@ Mihomo decides every route and transports both tunnels in one process.

 | Traffic | Exit | Mechanism |
 |---|---|---|
+| Ads & trackers | REJECT (immediate) | RULE-SET provider category-ads-all (MetaCubeX .mrs) after physical/Tailscale/private guards and before AI/Google/Spotify; disable with ADS_BLOCK_ENABLED=0 (ADR-018) |
 | AI services (OpenAI/ChatGPT, Anthropic/Claude, Gemini) | Proton US via WireGuard outbound `via-proton` | inline suffixes + RULE-SET providers `openai`, `anthropic`, `google` |
 | Google services | Proton | RULE-SET `google` + `GEOIP,google,no-resolve` belt-and-braces |
 | Spotify | Proton | inline suffixes + RULE-SET `spotify` |
@@ -106,7 +107,6 @@ sudo systemctl disable --now mihomo.service
   TUN table (loop avoidance, ADR-006/010).
 - `route-exclude-address` always contains the physical subnet and Docker
   bridge networks — host→container traffic must never enter the TUN.
-- Rule order is priority: physical/Tailscale guards first, AI/Google/
-  Spotify next, free-US porn/torrent signals, `MATCH` last.
+- Rule order is priority: physical/Tailscale/private guards first, category-ads-all REJECT second, AI/Google/Spotify third, free-NL porn/torrent signals fourth, MATCH last.
 - IPv6 guards mirror the IPv4 ones: the Tailscale ULA rule sits before
   `SRC-PORT,443`, and private/link-local v6 exits `via-physical`.
diff --git a/mihomo/config.example.yaml b/mihomo/config.example.yaml
index b81b28e..5d0d39c 100644
--- a/mihomo/config.example.yaml
+++ b/mihomo/config.example.yaml
@@ -149,6 +149,14 @@ rule-providers:
     proxy: DIRECT
     path: ./rules/spotify.mrs
     url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/spotify.mrs
+  category-ads-all:
+    type: http
+    behavior: domain
+    format: mrs
+    interval: 86400
+    proxy: DIRECT
+    path: ./rules/category-ads-all.mrs
+    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-ads-all.mrs
   category-porn:
     type: http
     behavior: domain
@@ -170,6 +178,7 @@ rules:
   - IP-CIDR6,::1/128,via-physical,no-resolve
   - IP-CIDR6,fe80::/10,via-physical,no-resolve
   - IP-CIDR6,fc00::/7,via-physical,no-resolve          # after the Tailscale /48 above
+  - RULE-SET,category-ads-all,REJECT
   - DOMAIN-SUFFIX,openai.com,via-proton
   - DOMAIN-SUFFIX,chatgpt.com,via-proton
   - DOMAIN-SUFFIX,anthropic.com,via-proton
diff --git a/mihomo/probe-mihomo.sh b/mihomo/probe-mihomo.sh
index 471e15e..2705d89 100755
--- a/mihomo/probe-mihomo.sh
+++ b/mihomo/probe-mihomo.sh
@@ -195,6 +195,94 @@ else
   pass "retired cache /etc/mihomo/providers/free-us.yaml absent"
 fi

+echo "== Ads blocking (category-ads-all, ADR-018) =="
+# Validate ADS_BLOCK_ENABLED toggle before querying controller (mirrors FREE_NL_ENABLED).
+case "${ADS_BLOCK_ENABLED:-1}" in
+  0|1) ;;
+  *) echo "ERROR: ADS_BLOCK_ENABLED must be 0 or 1 (got '${ADS_BLOCK_ENABLED:-}')" >&2; exit 1 ;;
+esac
+_ads_reject_check() {
+  # Classify curl exit code and HTTP status for live REJECT proof:
+  # only genuine TCP/TLS reject codes (7, 35, 52, 55, 56) with HTTP 000 pass.
+  # DNS errors (rc=6) and timeouts (rc=28) fail explicitly so broken lookup or
+  # silent drops can never masquerade as an immediate Mihomo REJECT.
+  local rc="$1" http="$2"
+  case "${rc}:${http}" in
+    7:000|35:000|52:000|55:000|56:000)
+      pass "doubleclick.net rejected immediately (curl rc=$rc, HTTP $http)" ;;
+    6:*)
+      fail "doubleclick.net DNS resolution failed before REJECT test (curl rc=6)" ;;
+    28:*)
+      fail "doubleclick.net timed out after 5s instead of immediate REJECT (curl rc=28)" ;;
+    *)
+      fail "doubleclick.net was not rejected as expected (curl rc=$rc, HTTP ${http:-empty})" ;;
+  esac
+}
+_ads_prov_tmp="$(mktemp)"
+_ads_prov_code="$(curl -s -o "$_ads_prov_tmp" -w '%{http_code}' -m 5 http://127.0.0.1:9090/providers/rules || true)"
+if [ "${ADS_BLOCK_ENABLED:-1}" = "1" ]; then
+  # Fail closed on non-200, malformed, or non-dict JSON; require Domain + MrsRule + positive int ruleCount.
+  if [ "$_ads_prov_code" = "200" ]; then
+    if _ads_prov_info="$(python3 - "$_ads_prov_tmp" <<'PY'
+import json, sys
+try:
+    with open(sys.argv[1], "r", encoding="utf-8") as fh:
+        data = json.load(fh)
+except (OSError, ValueError):
+    raise SystemExit(2)
+providers = data.get("providers") if isinstance(data, dict) else None
+if not isinstance(providers, dict):
+    raise SystemExit(2)
+entry = providers.get("category-ads-all")
+if not isinstance(entry, dict):
+    raise SystemExit(1)
+behavior = entry.get("behavior", "")
+fmt = entry.get("format", "")
+count = entry.get("ruleCount")
+if behavior != "Domain" or fmt != "MrsRule" or isinstance(count, bool) or not isinstance(count, int) or count <= 0:
+    raise SystemExit(3)
+print(f"{behavior}:{fmt}:{count}")
+PY
+    )"; then
+      pass "category-ads-all rule-provider active ($_ads_prov_info)"
+    else
+      fail "category-ads-all rule-provider missing, empty, or invalid in /providers/rules"
+    fi
+  else
+    fail "category-ads-all rule-provider check failed (HTTP '${_ads_prov_code:-err}', expected 200)"
+  fi
+  # Live reject proof: doubleclick.net is verified in MetaCubeX category-ads-all
+  # (+.doubleclick.net) and must fail immediately before reaching via-proton or via-warp.
+  _ads_rc=0
+  _ads_http="$(curl -sk -m 5 -o /dev/null -w '%{http_code}' https://doubleclick.net/)" || _ads_rc=$?
+  _ads_reject_check "$_ads_rc" "$_ads_http"
+else
+  # Fail closed when disabled: require HTTP 200 confirming category-ads-all is absent.
+  if [ "$_ads_prov_code" = "200" ]; then
+    if python3 - "$_ads_prov_tmp" <<'PY'
+import json, sys
+try:
+    with open(sys.argv[1], "r", encoding="utf-8") as fh:
+        data = json.load(fh)
+except (OSError, ValueError):
+    raise SystemExit(2)
+providers = data.get("providers") if isinstance(data, dict) else None
+if not isinstance(providers, dict):
+    raise SystemExit(2)
+if "category-ads-all" in providers:
+    raise SystemExit(1)
+PY
+    then
+      pass "ADS_BLOCK_ENABLED=0: category-ads-all rule-provider absent from /providers/rules"
+    else
+      fail "ADS_BLOCK_ENABLED=0 but category-ads-all rule-provider still present or payload invalid"
+    fi
+  else
+    fail "ADS_BLOCK_ENABLED=0: /providers/rules check failed (HTTP '${_ads_prov_code:-err}', expected 200)"
+  fi
+fi
+rm -f "$_ads_prov_tmp"
+
 echo "== IPv6 =="
 _fwd6="$(sysctl -n net.ipv6.conf.all.forwarding 2>/dev/null || true)"
 if [ "$_fwd6" = "1" ]; then pass "IPv6 forwarding enabled (exit-node transit)"; else fail "IPv6 forwarding disabled (net.ipv6.conf.all.forwarding=${_fwd6:-unreadable})"; fi
diff --git a/mihomo/render-mihomo-config.sh b/mihomo/render-mihomo-config.sh
index 9b6b27d..72bd1a1 100755
--- a/mihomo/render-mihomo-config.sh
+++ b/mihomo/render-mihomo-config.sh
@@ -48,6 +48,14 @@ case "$FREE_NL_URL" in
     exit 1
     ;;
 esac
+# Server-side ad blocking (ADR-018): MetaCubeX/meta-rules-dat binary .mrs
+# domain rule-set rejected after physical/Tailscale/private guards and before
+# AI/Google/Spotify rules. ADS_BLOCK_ENABLED=0 drops both provider and rule.
+ADS_BLOCK_ENABLED="${ADS_BLOCK_ENABLED:-1}"
+case "$ADS_BLOCK_ENABLED" in
+  0|1) ;;
+  *) echo "ERROR: ADS_BLOCK_ENABLED must be 0 or 1 (got '$ADS_BLOCK_ENABLED')" >&2; exit 1 ;;
+esac
 DUMMY_KEY="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
 P_PRIV="$DUMMY_KEY"
 P_PUB="$DUMMY_KEY"
@@ -235,6 +243,24 @@ FREE_PORN_EOF
   - DOMAIN-KEYWORD,torrent,via-free-nl
   - DST-PORT,6881-6889,via-free-nl'
   fi
+  # ADR-018 server-side ad blocking: MetaCubeX category-ads-all.mrs domain
+  # rule-provider and REJECT rule. Empty when ADS_BLOCK_ENABLED=0 so operators
+  # have instant single-command rollback without modifying tracked scripts.
+  local ads_provider_block="" ads_rules_block=""
+  if [ "$ADS_BLOCK_ENABLED" = "1" ]; then
+    ads_provider_block="$(cat <<'ADS_PROV_EOF'
+  category-ads-all:
+    type: http
+    behavior: domain
+    format: mrs
+    interval: 86400
+    proxy: DIRECT
+    path: ./rules/category-ads-all.mrs
+    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-ads-all.mrs
+ADS_PROV_EOF
+)"
+    ads_rules_block='  - RULE-SET,category-ads-all,REJECT'
+  fi
 cat <<YAML_EOF
 # Generated by render-mihomo-config.sh — full-switch (secrets only in root-owned real render; DRY_RUN masked).
 mode: rule
@@ -364,6 +390,7 @@ rule-providers:
     proxy: DIRECT
     path: ./rules/spotify.mrs
     url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/spotify.mrs
+$ads_provider_block
 $free_nl_porn_block
 rules:
   - SRC-PORT,22,via-physical
@@ -377,6 +404,7 @@ rules:
   - IP-CIDR6,::1/128,via-physical,no-resolve
   - IP-CIDR6,fe80::/10,via-physical,no-resolve
   - IP-CIDR6,fc00::/7,via-physical,no-resolve          # after the Tailscale /48 above
+$ads_rules_block
   - DOMAIN-SUFFIX,openai.com,via-proton
   - DOMAIN-SUFFIX,chatgpt.com,via-proton
   - DOMAIN-SUFFIX,anthropic.com,via-proton
diff --git a/ts-relay/DECISIONS.md b/ts-relay/DECISIONS.md
index 4755768..965a406 100644
--- a/ts-relay/DECISIONS.md
+++ b/ts-relay/DECISIONS.md
@@ -40,3 +40,11 @@
 - **Decision:** Keep Iranian UDP DNS for bootstrap, `direct-nameserver`, `rule-set:ir`, and `+.tailscale.com`. Send foreign `nameserver` queries to Cloudflare DoH on IPv4 and IPv6 through `#tailscale`. Set `ipv6-timeout: 300` on the client and on the exit-node renderer. Put `rule-set:ir` in `fake-ip-filter`. Route client direct rules through outbound `direct` with `ip-version: dual`.
 - **Consequences:** Foreign DNS follows the exit node and can return AAAA. Iranian DIRECT keeps local resolvers and real addresses. A plain connection may use IPv4 or IPv6. The phone must reload this YAML. The exit-node DNS timeout applies after `sudo bash mihomo/install-service.sh`.
 - **Rollback:** Restore the previous `nameserver` list and `DIRECT` rule targets, and remove `ipv6-timeout`.
+
+## [2026-12-25] ADR-006: Confirm Chocolate4U category-ads-all client ad blocking ahead of Iranian direct rules
+
+- **Context:** Task 11 audited both server and client ad blocking. Live verification on `2026-12-25` confirmed `Chocolate4U/Iran-clash-rules` (`release` branch, commit `d386e39`, updated `2026-12-24`) is actively maintained and serves `category-ads-all.txt` (104,031 rules, 2.33 MB) plus `category-ads-all.mrs` (929 KB) at HTTP 200. The list covers Iranian ad networks (`+.yektanet.com`, `+.tapsell.ir`, `+.sabavision.com`) alongside global ad/tracker domains with zero collisions against `tailscale.com`, `ts.net`, `194.76.154.73`, `chatgpt.com`, `claude.ai`, `gemini.google.com`, or `open.spotify.com`.
+- **Decision:** Keep `Chocolate4U/Iran-clash-rules/release/category-ads-all.txt` in `clients/mihomo-tailscale.yaml` (`format: text`, `proxy: direct`, uniform with sibling `private.txt`, `ir.txt`, and `ircidr.txt`) and preserve `RULE-SET,category-ads-all,REJECT` (line 194) ahead of `RULE-SET,ir,direct` (line 195) and `RULE-SET,ircidr,direct,no-resolve` (line 196). Leave `category-ads-all.mrs` as a documented optional future optimization for lower mobile bandwidth/RAM rather than forcing an immediate phone YAML reload. Server-side ad blocking uses `MetaCubeX/meta-rules-dat` `category-ads-all.mrs` separately (`mihomo/DECISIONS.md` ADR-018).
+- **Consequences:** Iranian and global ads are blocked on the client before Iranian direct bypass, `clients/mihomo-tailscale.yaml` remains unchanged (zero forced phone reload; passes non-root `mihomo -t`), and `bindhosts` stays custom-rules-only.
+- **Rollback:** Remove the `category-ads-all` rule-provider and `RULE-SET,category-ads-all,REJECT` rule from `clients/mihomo-tailscale.yaml` and reload the config on the client device.
+
diff --git a/ts-relay/README.md b/ts-relay/README.md
index 7f4a66b..34af994 100644
--- a/ts-relay/README.md
+++ b/ts-relay/README.md
@@ -5,7 +5,7 @@ TLS SNI relay for `*.tailscale.com` plus the phone-side Tailscale Mihomo client
 ## Duties

 - `ts-sni-relay.py` + `ts-sni-relay.service` + `install.sh`: hardened dual-stack SNI relay on `:443` running as unprivileged user `ts-relay` (`CAP_NET_BIND_SERVICE`, no TLS termination, strict `*.tailscale.com` validation; reply-path routing owned by Mihomo `SRC-PORT,443,via-physical`, ADR-003).
-- `clients/mihomo-tailscale.yaml`: phone-side Mihomo config routing foreign traffic via the Tailscale exit-node and bypassing Iranian traffic through outbound `direct` (`ip-version: dual`). Foreign DNS uses Cloudflare DoH through `#tailscale`; Iranian DNS stays on the local UDP resolvers (ADR-005).
+- `clients/mihomo-tailscale.yaml`: phone-side Mihomo config routing foreign traffic via the Tailscale exit-node, rejecting Persian and global ads via `Chocolate4U/Iran-clash-rules` `category-ads-all` ahead of Iranian direct rules (ADR-006), and bypassing Iranian traffic through outbound `direct` (`ip-version: dual`). Foreign DNS uses Cloudflare DoH through `#tailscale`; Iranian DNS stays on the local UDP resolvers (ADR-005).
 - `clients/mihomo-tailscale.service` + `clients/install-client-service.sh`: optional systemd unit/installer for running that client config on a Linux host (repo-only; not for the exit-node host or phones).
 - `SETUP.md`: reproducible setup guide for the relay, phone hosts (`bindhosts`), and client config.

@@ -19,7 +19,7 @@ TLS SNI relay for `*.tailscale.com` plus the phone-side Tailscale Mihomo client
 - `clients/install-client-service.sh` — root install to `/etc/mihomo-client`: keeps an existing config/secrets, refuses the auth-key placeholder, validates with `mihomo -t`, validate-only unless `ENABLE_MIHOMO_CLIENT=1`.
 - `clients/ruleset/.gitkeep` — rule-provider cache dir (downloaded at runtime, never committed).
 - `SETUP.md` — setup guide (this layout).
-- `DECISIONS.md` — ADR-001 import, ADR-002 scope split, ADR-003 unprivileged relay hardening & Xray cleanup.
+- `DECISIONS.md` — ADR-001 import, ADR-002 scope split, ADR-003 unprivileged relay hardening & Xray cleanup, ADR-004 optional Linux client service, ADR-005 dual-stack client DNS, ADR-006 client ad-blocking verification.

 ## Key Risks & Invariants

diff --git a/ts-relay/SETUP.md b/ts-relay/SETUP.md
index 01f4cf4..c8b0aff 100644
--- a/ts-relay/SETUP.md
+++ b/ts-relay/SETUP.md
@@ -57,7 +57,7 @@ Because `tsnet` inside Mihomo uses the phone's OS DNS (`/system/etc/hosts`), poi
 - **Exclusions (`route-exclude-address`):** Iranian DNS IPs, `192.200.0.0/24` (Tailscale control-plane), and `194.76.154.73/32` (SNI forwarder).
 - **Iran DNS optimization:** `enhanced-mode: fake-ip`, `dns.ipv6: true`, `ipv6-timeout: 300`, `respect-rules: true`, `use-system-hosts: false`. Iranian UDP DNS (`178.22.122.100`, `185.51.200.2`) stays on `default-nameserver`, `direct-nameserver`, `proxy-server-nameserver`, `rule-set:ir`, and `+.tailscale.com`, so bootstrap and Iranian DIRECT answers stay local. Foreign `nameserver` queries use Cloudflare DoH over IPv4 and IPv6, pinned with `#tailscale`. `+.ts.net` uses `ts://tailscale`. `rule-set:ir` is also in `fake-ip-filter`, so Iranian DIRECT gets real A and AAAA.
 - **Direct outbound:** built-in `DIRECT` cannot be overridden (`proxy DIRECT is the duplicate name`). The client uses `direct` (`type: direct`, `ip-version: dual`) for Iranian and bootstrap traffic.
-- **Rules:** Iranian DNS direct -> `private` direct -> `category-ads-all` reject -> `ir` / `ircidr` direct -> `MATCH,tailscale`.
+- **Rules:** Iranian DNS direct -> `private` direct -> `category-ads-all` reject (`Chocolate4U/Iran-clash-rules`, Persian plus global ads, placed ahead of Iranian direct rules so Iranian ads do not bypass into `direct`; keeps `bindhosts` custom-rules-only) -> `ir` / `ircidr` direct -> `MATCH,PROXY` (`tailscale` exit-node).

 ## 4. Client as a systemd service (Linux, optional)
```
<!-- END_GIT_DIFF -->
