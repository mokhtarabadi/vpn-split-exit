# Task 16: Route Grok and xAI through Proton in split presets

**File:** `tasks/completed/16-route-grok-xai-via-proton.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-26T05:54:48Z
**Submitted:** 2026-12-26T05:41:23Z
**Started:** 2026-12-26T05:39:30Z
**Estimate:** 1h
**Deadline:** 2026-12-26

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh`
- `mihomo/probe-mihomo.sh`
- `mihomo/config.example.yaml`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `README.md`
- `CHANGELOG.md`

## Goal

Add Grok and xAI to the same Proton split path already used for OpenAI, Anthropic, Google, and Spotify, so `PRESET=full` and `PRESET=split` send those domains through `via-proton` while leaving `x.com` and `twitter.com` on the default WARP exit.

## Manager's Notes

- Original request: add Grok and xAI to AI routing like Google and the other split services, in presets such as `split`. Review first, then implement only after approval.
- Scope confirmed by Manager: Grok and xAI only. Do not route all of `x.com` or `twitter.com` through Proton.
- Track this work in Kanban. Do not implement until the Manager approves the plan.
- Current split contract: `USE_SPLIT_RULES=1` only for `full` and `split`. Inline suffixes plus MetaCubeX `.mrs` providers send AI, Google, and Spotify to `via-proton`. `proton` and `warp` have no split rules.
- Live controller on review day already runs the split shape: 26 rules, AI/Google/Spotify to `via-proton`, `MATCH` to `via-warp`, no Free-NL. Connections for `docs.grok.com` and `docs.x.ai` currently `Match` to `via-warp`.
- Upstream MetaCubeX `xai.mrs` and `xai.list` exist. `xai.list` is `+.grok.com`, `+.grok.x.com`, `+.grokbot.com`, `+.grokipedia.com`, `+.x.ai`. There is no `grok.mrs`. v2fly `data/xai` matches that set. Official xAI quickstart names `api.x.ai`, which `+.x.ai` covers.
- Phone client YAML has no per-service AI rules. Tailscale peers inherit the server split, so `ts-relay/` stays unchanged.
- Keep ads `REJECT` ahead of the new Proton rules. Keep IPv6, the 11 infrastructure guards, ADR-021 tunnel-aligned DNS, and ADR-019 preset gates unchanged.
- Live apply remains a Manager `sudo` step. Hands verification stays non-root and must not read `/etc/wireguard/proton.conf`, `/etc/usque/config.json`, or `/etc/mihomo/config.yaml`.
- ZAC applies: no `git add`, `git commit`, `git checkout`, or `git push`.

## Local TODOs

- [x] Add MetaCubeX `xai` rule-provider, inline Grok/xAI suffixes, and matching `nameserver-policy` entries in `mihomo/render-mihomo-config.sh` for `full` and `split`
- [x] Mirror the same provider, suffixes, and DNS policy in `mihomo/config.example.yaml`
- [x] Extend `mihomo/probe-mihomo.sh` DNS policy and split egress checks for Grok/xAI
- [x] Sync `mihomo/README.md`, `mihomo/DECISIONS.md`, root `README.md`, and `CHANGELOG.md`
- [x] Run non-root verification: `bash -n`, DRY_RUN renders, dummy `mihomo -t`, and probe helper checks

## Acceptance Criteria

- [x] `PRESET=full` and `PRESET=split` renders include rule-provider `xai` from `https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/xai.mrs`, `RULE-SET,xai,via-proton`, and inline `DOMAIN-SUFFIX` rules for `grok.com`, `x.ai`, `grok.x.com`, `grokbot.com`, and `grokipedia.com` to `via-proton`
- [x] The same presets resolve those Grok/xAI names and `rule-set:xai` through `[1.1.1.1#via-proton, 1.0.0.1#via-proton]`
- [x] `PRESET=proton` and `PRESET=warp` still omit split rules and the `xai` provider
- [x] No `DOMAIN-SUFFIX` rule sends `x.com` or `twitter.com` to `via-proton`
- [x] Existing OpenAI, Anthropic, Google, Spotify, ads, IPv6, infrastructure guards, and ADR-021 DNS behavior stay intact
- [x] `mihomo/probe-mihomo.sh` fails closed if the new DNS policy or a Grok/xAI Proton chain is missing under `full` or `split`
- [x] `ts-relay/` is unchanged
- [x] Slice docs, root README, and CHANGELOG describe Grok/xAI as Proton-split traffic

## Verification Evidence

- **Test command:** rtk test --shell bash 'bash /tmp/task16-suite.sh'
- **Expected result:** DRY_RUN `full` and `split` contain `xai` provider, Grok/xAI Proton rules, and `#via-proton` DNS policy; `proton` and `warp` omit them; dummy `mihomo -t` succeeds; exit code 0
- **Actual result:** `rtk test --shell bash 'bash /tmp/task16-suite.sh'` exited 0. Visible tail: `configuration file /home/mohammad/vpn-split-exit/ts-relay/clients/mihomo-tailscale.yaml test is successful`, `PROBE_UNIT_TESTS_22_OF_22_OK`, `TASK16_SUITE_OK`. Earlier suite markers `RENDER_AND_EXCLUSION_INVARIANTS_OK` and the other `mihomo -t` success lines were collapsed by the RTK tail, and the suite uses `set -euo pipefail`, so those gates had to pass before `TASK16_SUITE_OK`. Standalone `CHANGELOG_HEADERS_OK` exit 0. `git --no-pager diff --name-only ts-relay/` printed empty output and exit 0. Stack-skill skip: root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, mihomo/mihomo.service, ts-relay/clients/*.yaml, ts-relay/ts-sni-relay.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t + python unit tests used`.
- **Exit code:** 0

- **Closure gate command:** rtk test --shell bash 'bash /tmp/task16-closure-gate.sh'
- **Closure expected result:** `CLOSURE_INVARIANTS_OK`, 6/6 `test is successful`, `FULL_SUITE_CLOSURE_GATE_OK`, exit code 0
- **Closure actual result:** `rtk test --shell bash 'bash /tmp/task16-closure-gate.sh'` exited 0. Visible tail: `configuration file /home/mohammad/vpn-split-exit/ts-relay/clients/mihomo-tailscale.yaml test is successful` and `FULL_SUITE_CLOSURE_GATE_OK`. Earlier markers `CLOSURE_INVARIANTS_OK` and the other `mihomo -t` success lines were collapsed by the RTK tail. The gate uses `set -euo pipefail`, so those gates had to pass before `FULL_SUITE_CLOSURE_GATE_OK`. Standalone `CHANGELOG_HEADERS_OK` exit 0. `git --no-pager diff --cached --name-only ts-relay/` and `git --no-pager diff --name-only ts-relay/` printed empty output and exit 0. `AGENTS.md` and `docs/conventions.md` name no additional full-suite closure command beyond `rtk test`, `bash -n`, and recorded evidence.
- **Closure exit code:** 0

> Verification runner rule: `[exact command]` is the complete underlying test command. The first verification run MUST use the `rtk test` prefix; record the exact prefixed command above. A raw rerun is allowed only after a failed RTK run for detailed diagnostics.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** A missing `grok.x.com` rule would leave Grok-on-X traffic on WARP. Routing all of `x.com` would pull unrelated X traffic onto Proton. A DNS policy miss would resolve Grok on the WARP path while traffic later exits Proton.
- **Rollback plan:** Revert the renderer, probe, example YAML, and docs, then Manager re-runs the current live preset install. No secret files are edited in place.

---

## Execution Log & Reasoning

- Validation read `AGENTS.md` and `docs/conventions.md`. `DESIGN.md`, `docs/architecture.md`, `docs/data_model.md`, and `.opencode/memory/index.md` were absent and skipped. MCP memory had no namespaces. Cognitive mode is `manual`, so `brain_turn` was not called. The implementation XML did not violate ZAC, secret-file, or `ts-relay/` boundaries.
- `schedule_tasks` wrote Estimate `1h` and Deadline `2026-12-26`. `claim_next` moved the file to `tasks/in-progress/` and wrote Status `in-progress` plus Started `2026-12-26T05:39:30Z`. The `**File:**` header stayed on the backlog path, so it was synced to `tasks/in-progress/16-route-grok-xai-via-proton.md`. Estimate and Deadline were not hand-edited.
- Assumption A1: `mihomo/README.md` ads-order and rule-order lines named the same split set as the routing contract, so those two lines were updated with Grok/xAI to keep the slice docs consistent.
- `mihomo/render-mihomo-config.sh` gained `rule-set:xai`, five Grok/xAI DNS suffixes, the MetaCubeX `xai` provider, five `DOMAIN-SUFFIX` rules, and `RULE-SET,xai,via-proton`, all only under `USE_SPLIT_RULES=1`. Comments state that Grok/xAI stay in the split presets and that `x.com` and `twitter.com` stay on WARP. `bash -n` exited 0.
- `mihomo/config.example.yaml` mirrors the same DNS policy, provider, and rules. Dummy keys were left unchanged.
- `mihomo/probe-mihomo.sh` `_dns_tunnel_check` now requires the xAI policy on `full`/`split`, rejects `+.x.com` and `+.twitter.com`, and rejects the new suffixes on simple presets. `full|split` egress proof adds `chain_assert` for `docs.x.ai` and `grok.com`. `_xai_provider_check` validates `/providers/rules` fail-closed. `bash -n` exited 0.
- Docs sync: `mihomo/README.md`, ADR-023 in `mihomo/DECISIONS.md`, root `README.md`, and one `CHANGELOG.md` bullet under the existing `### Changed` heading.
- Read-only hold check: `https://docs.x.ai/` code=200 size=8192 time=4.383649s; `https://grok.com/` code=200 size=6836 time=4.002329s. Both connections stayed open under `--limit-rate 2k`, which is enough for `chain_assert` to observe the live chain after the Manager applies the new config.
- Live Mihomo was not re-rendered or restarted. No secret files were read. `/tmp/task16-suite.sh` was removed after the suite.
- External Brain [QA Engineer]: VERDICT: QA_PASSED (Pass 1; CITE: mihomo/render-mihomo-config.sh:422, mihomo/render-mihomo-config.sh:516, mihomo/render-mihomo-config.sh:588, mihomo/probe-mihomo.sh:292, mihomo/probe-mihomo.sh:587).
- External Brain [Code Reviewer]: APPROVED -> PO_REVIEW_PENDING (0 [BLOCKER], 0 [SHOULD FIX], 0 [NIT] across 7 staged files; ts-relay/ untouched; full dual-stack IPv4+IPv6 preserved).
- Manager PO Approval: Standalone 'Approved for closure' received in External Brain chat at 2026-12-26T05:44:00Z and verified standalone in Hands chat outside closure XML.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `bc16bdcc2f90ed5f10c31a6f2fe060a65e16299d`
<!-- END_GIT_DIFF -->
