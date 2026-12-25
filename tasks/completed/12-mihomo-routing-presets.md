# Task 12: Add selectable routing presets to server Mihomo config

**File:** `tasks/completed/12-mihomo-routing-presets.md`
**Source:** manager
**Type:** feature
**Status:** closed
**Finished:** 2026-12-25T13:50:58Z
**Submitted:** 2026-12-25T13:08:16Z
**Started:** 2026-12-25T13:05:22Z

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh`
- `mihomo/install-service.sh`
- `mihomo/probe-mihomo.sh`
- `mihomo/config.example.yaml`
- `mihomo/mihomo.service`
- `mihomo/ipv6-forwarding.conf`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `README.md`
- `CHANGELOG.md`

## Goal

Add selectable `PRESET=full|proton|warp|split` generation, install, and probe support for the server Mihomo routing layer while preserving 100% IPv6, mandatory infrastructure guards, and `ADR-011` direct Cloudflare DoH DNS, enabling clean single-command deployment of `PRESET=proton`.

## Manager's Notes

- Keep the current full split setup as default (`PRESET=full`).
- Add four selectable presets:
  - `full`: current setup (ads `REJECT`, AI/Google/Spotify -> `via-proton`, porn/torrent -> `via-free-nl`, default -> `via-warp`).
  - `proton`: simple all-Proton mode (no split routing rules, everything -> `via-proton`, immediate deployment target).
  - `warp`: simple all-WARP mode (no split routing rules, everything -> `via-warp`).
  - `split`: AI, Google, and Spotify -> `via-proton`, everything else -> `via-warp` (no `via-free-nl`).
- Preserve 100% IPv6 support across all presets (`ipv6: true`, `tun.inet6-address`, `SKIP_SYSTEM_IPV6_CHECK=1`, `ipv6-forwarding.conf`, `dns.ipv6: true`, `dns.ipv6-timeout: 300`, IPv6 infrastructure guards, `ip-version: dual`).
- Approved Option O1 keeps `ADR-011` direct Cloudflare DoH DNS (`redir-host`) unchanged across all presets (empirically faster `88 ms` vs `635 ms` over Proton HTTPS, proven IPv6 `AAAA`, avoids Tailscale `/etc/resolv.conf` hijack pitfall).
- Always keep the 11 infrastructure safety guards (SSH `:22`, Tailscale v4/v6, SNI relay `:443`, private v4/v6 CIDRs), Docker bridge routes/interfaces, and `cloudflared` UID exclusion in every preset.
- `ADS_BLOCK_ENABLED` defaults to `1` in `full`/`split` and `0` in `proton`/`warp` (explicit opt-in `1` supported; `sniffer` and `disable-qtype-65` couple automatically to active domain rules).
- Keep `ts-relay/clients/mihomo-tailscale.yaml` untouched. Live deploy (`sudo PRESET=proton bash mihomo/install-service.sh` and `PRESET=proton bash mihomo/probe-mihomo.sh`) remains a Manager step.

## Local TODOs

- [x] Add `PRESET=full|proton|warp|split` logic, validation, scoped proxies, and coupled sniffer/DNS qtype-65 handling to `mihomo/render-mihomo-config.sh`
- [x] Update `mihomo/install-service.sh` with `PRESET` validation, preset-scoped credential checks, and forwarded `PRESET` render/probe output
- [x] Update `mihomo/probe-mihomo.sh` to validate and verify all four presets (`full`, `proton`, `warp`, `split`) including full IPv6, container, UDP, and outbound checks
- [x] Update `mihomo/config.example.yaml`, `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-019`), root `README.md`, and `CHANGELOG.md`
- [x] Run full non-root verification matrix (`bash -n`, 7 rendered preset combos through `mihomo -t`, negative env-gate tests, probe helper unit tests)

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` validates `PRESET=full|proton|warp|split` (default `full`), rejects invalid `PRESET`, rejects contradictory `FREE_NL_ENABLED=1` / `FREE_NL_URL` outside `full`, and keeps retired `FREE_US_*` rejection
- [x] Every preset preserves all 11 infrastructure guards, `cloudflared` UID exclusion, Docker bridge routes/interfaces, `ADR-011` real-IP DoH DNS, and full IPv6 flags
- [x] `proton` and `warp` omit unused outbounds, omit `rule-providers:` when `ADS_BLOCK_ENABLED=0`, disable `sniffer` and `disable-qtype-65` when no domain rules are active, and auto-enable both if `ADS_BLOCK_ENABLED=1`
- [x] `mihomo/install-service.sh` validates `PRESET`, checks only credentials required by the active preset, forwards `PRESET` to the renderer, and prints the matching `PRESET=$PRESET bash mihomo/probe-mihomo.sh` command
- [x] `mihomo/probe-mihomo.sh` validates `PRESET` and verifies preset-specific outbounds (including HTTP 404 absence of unused outbounds), IPv4/IPv6 egress, container egress, UDP/123, ads, and free-NL expectations
- [x] All 7 rendered preset combinations plus `mihomo/config.example.yaml` and untouched `ts-relay/clients/mihomo-tailscale.yaml` pass non-root `/usr/local/bin/mihomo -t`
- [x] `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-019`), `README.md`, and `CHANGELOG.md` are synced; `ts-relay/` files remain untouched
- [x] Live apply remains a Manager `sudo` step with zero `sudo -S` password piping

## Verification Evidence

- **Test command:** `rtk test --shell bash 'bash /tmp/task12-suite.sh'`
- **Expected result:** exit 0; last markers include `PROBE_HELPER_TESTS_OK` and `TASK12_SUITE_OK`; `mihomo -t` succeeds for 7 patched preset renders, `mihomo/config.example.yaml`, and untouched `ts-relay/clients/mihomo-tailscale.yaml`
- **Actual result:** RTK suite exit 0. Last lines: `configuration file /home/mohammad/vpn-split-exit/ts-relay/clients/mihomo-tailscale.yaml test is successful`, `PROBE_HELPER_TESTS_OK`, `TASK12_SUITE_OK`. Follow-up greps: `grep -c '^### Added$' CHANGELOG.md` = 1; `git --no-pager diff --name-only ts-relay/` printed nothing. Live `bash mihomo/probe-mihomo.sh` and `sudo PRESET=proton bash mihomo/install-service.sh` were not run.
- **Exit code:** 0
- **Stack-skill skip:** root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, ts-relay/clients/*.yaml, ts-relay/*.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t used`.
- **QA Hotfix #1 test command:** `rtk test --shell bash 'bash /tmp/task12-hotfix1-suite.sh'`
- **QA Hotfix #1 expected result:** exit 0; `TASK12_HOTFIX1_UNIT_TESTS_OK` (all 8 `_match_conn_chain` cases + 4 `_google6_via` preset cases) and `LIVE_PROTON_CHAIN_ASSERT_OK` (`speed.cloudflare.com` and `gemini.google.com` chained via `via-proton`)
- **QA Hotfix #1 actual result:** RTK suite exit 0. Output: `TASK12_HOTFIX1_UNIT_TESTS_OK`, `OK speed.cloudflare.com chained via via-proton`, `OK gemini.google.com chained via via-proton`, `LIVE_PROTON_CHAIN_ASSERT_OK`. `bash -n mihomo/render-mihomo-config.sh mihomo/install-service.sh mihomo/probe-mihomo.sh` exited 0.
- **QA Hotfix #1 exit code:** 0

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Missing infrastructure guards or wrong outbound selection in a simple preset could lock out SSH, break Tailscale/relay/Docker, or fail `mihomo -t`. Running `probe-mihomo.sh` without matching `PRESET` causes false probe failures.
- **Rollback plan:** Run `sudo PRESET=full bash mihomo/install-service.sh` to return immediately to the previous full split config, or revert the commit and re-run `install-service.sh`.

---

## Execution Log & Reasoning

Created as Task 12 after Manager approved Option O1 blueprint.

- Step 1 complete: `ACTIVE_DUPS` empty, `NEXT_ID=12`, collision check clear. Wrote the backlog file, claimed via `claim_next`, and synced stale `**File:**` / `**Status:**` headers to `tasks/in-progress/` and `in-progress`.
- `mihomo/render-mihomo-config.sh` now validates `PRESET` (default `full`), scopes Free-NL and ads defaults, parses only the secrets the preset needs, and emits preset-scoped outbounds, rule-providers, sniffer, and `disable-qtype-65`. Infrastructure guards, Docker bridges, `cloudflared` exclusion, IPv6 flags, and ADR-011 DoH DNS stay identical on every preset.
- `mihomo/install-service.sh` validates `PRESET` before the root check, requires only the credential files the preset uses, forwards `PRESET` into the renderer, and prints `PRESET=$PRESET bash mihomo/probe-mihomo.sh`. The validate-only heredoc stays single-quoted; the probe line is printed with `printf` so `PRESET` expands.
- `mihomo/probe-mihomo.sh` validates preset gates up front, checks preset outbounds with fail-closed JSON helpers, and dispatches IPv4/IPv6, container, and UDP checks. Existing `_ads_reject_check` and dict-guarded ads parsers were left intact. Non-full presets also assert the `free-nl` provider is absent.
- Docs synced: `mihomo/config.example.yaml`, `mihomo/README.md`, `mihomo/DECISIONS.md` ADR-019, root `README.md`, and `CHANGELOG.md`. `ts-relay/` was not edited.
- Assumption A1: installer `PROTON_CONF` / `USQUE_CONF` overrides are honored in the new credential checks, matching the renderer env contract.
- Live deploy remains a Manager step: `sudo PRESET=proton bash mihomo/install-service.sh` then `PRESET=proton bash mihomo/probe-mihomo.sh`. Rollback: `sudo PRESET=full bash mihomo/install-service.sh`. Zero `sudo -S` password piping. Live host apply was not performed.
- QA Hotfix #1: Re-opened the task from `tasks/qa/` to `tasks/in-progress/` with `git mv` and synced `**File:**`. Hardened only `mihomo/probe-mihomo.sh` while leaving the other seven reviewed files untouched. D1: added `_match_conn_chain()` and updated `chain_assert()` to match live `/connections` by `metadata.host` or canonicalized IPv4/IPv6 `metadata.destinationIP` (fixing empty `metadata.host` when `sniffer.enable=false` under `proton`/`warp`), fail closed on non-dict/malformed JSON, and terminate the background `curl` once matched. D2: switched the IPv6 Google pass label to `via-warp` when `PRESET=warp`. Verified via `rtk test` unit tests and live non-root `chain_assert` against the running `PRESET=proton` host.
- QA 2026-12-25: VERDICT: QA_PASSED (External Brain QA Engineer re-audit after QA Hotfix #1 verified D1 and D2 via 12 unit tests plus live PRESET=proton chain_assert; CITE: mihomo/probe-mihomo.sh:176, mihomo/probe-mihomo.sh:232, mihomo/probe-mihomo.sh:519, mihomo/render-mihomo-config.sh:29, mihomo/install-service.sh:9).
- Review 2026-12-25: APPROVED / PO_REVIEW_PENDING (External Brain Code Reviewer passed all 6 blast-radius categories; 0 blockers, 0 should-fix, 0 nits).
- PO Closure Approval: Approved for closure at 2026-12-25T13:50:58Z (2026-12-25T14:50:58+01:00).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `ce4c0212c909b393f0a6eabc97548d4f2099a9e4`
<!-- END_GIT_DIFF -->
