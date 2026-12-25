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
**Factual Git Diff:** Stored in Commit Hash: `82bc1dee79f58d42a86512084ae297427d0d621b`
<!-- END_GIT_DIFF -->
