# Task 15: Route VPS tailscaled exit-node DNS through Mihomo local listener

**File:** `tasks/completed/15-route-tailscale-exit-dns-via-mihomo.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-25T16:03:24Z
**Submitted:** 2026-12-25T15:30:04Z
**Started:** 2026-12-25T15:27:38Z
**Estimate:** 2h
**Deadline:** 2026-12-25

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh`
- `mihomo/tailscale-dns-hook.sh`
- `mihomo/mihomo.service`
- `mihomo/install-service.sh`
- `mihomo/probe-mihomo.sh`
- `mihomo/config.example.yaml`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `CHANGELOG.md`

## Goal

Eliminate the VPS `tailscaled` (`100.100.100.100`) exit-node DNS leak over `ens3` (`194.76.154.0/24` to Google Brussels and Cloudflare Paris via `ip rule 5210` DoH TCP/443) by binding Mihomo's local DNS listener at `198.19.0.1:53` on `lo`, routing `tailscaled` upstream DNS to `198.19.0.1` via an idempotent fail-safe systemd lifecycle hook, adding direct `+.tailscale.com`/`.io` bootstrap policies, and enforcing `@100.100.100.100` anti-leak + dual-stack IPv4/IPv6 checks in `mihomo/probe-mihomo.sh` across all four presets (`full`, `split`, `proton`, `warp`).

## Brainstorming Session (Selection Reference)

- **summary:** Both official Tailscale clients and Mihomo `type: tailscale` clients (`adapter/outbound/tailscale.go` `lc.QueryDNS`) send exit-node DNS to VPS `tailscaled` (`100.100.100.100`). VPS `tailscaled` reads `/etc/resolv.pre-tailscale-backup.conf` (`1.1.1.1`, `8.8.8.8`), upgrades both to DoH TCP/443 (`publicdns.go`), and dials them with `fwmark 0x80000` (bypassing `mihomo0` via `ip rule 5210`). Selected Option O1 binds `dns.listen: 198.19.0.1:53` on `lo` and points `tailscaled` exclusively to `198.19.0.1` via a systemd lifecycle hook.
- **persona_responses:** Software Architect (`198.19.0.1:53` on `lo` hits priority-0 `local` table ahead of rule `5210`, absent from `publicdns.go`, never public); UI/UX Designer (skipped, no UI surface); Senior Programmer (atomic backups, idempotent prepare/enable/disable `+` hooks, direct `+.tailscale.com`/`.io` policies); Project Planner (schedule as Task 15, zero `ts-relay/` changes); Sprint Strategist (scoped strictly to `mihomo/` + `CHANGELOG.md`); QA Engineer (`_dns_tunnel_check` + `_tailscale_dns_leak_check` + 8 mock hook tests + 6x `mihomo -t` + full dual-stack IPv4/IPv6); Code Reviewer (no wildcard port 53, safe rollback on stop/failure).
- **tradeoffs:** T1 (dedicated `198.19.0.1:53` on `lo` vs wildcard `:53` open resolver risk); T2 (systemd lifecycle hook preserving WireGuard sessions vs manual `/etc/resolv.conf` hacks); T3 (direct `+.tailscale.com`/`.io` policies preventing control-plane bootstrap deadlocks vs tunneling control-plane DNS).
- **conflict_resolution:** Resolved in favor of Option O1 (`198.19.0.1:53` on `lo` + idempotent hook + direct `+.tailscale.com`/`.io`), leaving `ts-relay/` untouched.
- **options_ranked:** O1 (Rank 1, Selected: `dns.listen: 198.19.0.1:53` + `tailscale-dns-hook.sh` + direct Tailscale control-plane policies + probe anti-leak); O2 (Rank 2: `systemd-resolved` stub — unnecessary extra daemon); O3 (Rank 3: client-only changes — does not fix official Tailscale app clients).
- **final_recommendation:** Option `O1` governed by `T1`–`T3`.
- **selected_path:** Implement O1 across `mihomo/` and `CHANGELOG.md`, verify non-root, then Manager runs `sudo PRESET=proton bash mihomo/install-service.sh`.

## Local TODOs

- [x] Update `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` with `listen: 198.19.0.1:53` and direct `+.tailscale.com`/`.io` policies
- [x] Create `mihomo/tailscale-dns-hook.sh` (mode `0755`)
- [x] Update `mihomo/mihomo.service` and `mihomo/install-service.sh` to install and wire the hook
- [x] Extend `mihomo/probe-mihomo.sh` (`_dns_tunnel_check`, `_tailscale_dns_leak_check`, `@198.19.0.1` + `@100.100.100.100` dual-stack checks)
- [x] Sync `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-022`), and `CHANGELOG.md`
- [x] Run full non-root verification suite (6x `mihomo -t`, 8 hook tests, 16 probe tests, dual-stack invariants)

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` include `listen: 198.19.0.1:53` and direct `+.tailscale.com` / `+.tailscale.io` `[1.1.1.1, 1.0.0.1]` policies across all 4 presets with zero `8.8.8.8` and full dual-stack IPv4+IPv6 intact
- [x] `mihomo/tailscale-dns-hook.sh` is executable (`0755`), DSP-compliant (`set -euo pipefail`, `# Sibling Docs:`, zero `2>/dev/null`), rejects wildcard `DNS_IP`, backs up original resolver once, bounces `--accept-dns` safely, and restores on `disable`
- [x] `mihomo/mihomo.service` orders after `tailscaled.service`, keeps `mihomo -t` first, keeps `SKIP_SYSTEM_IPV6_CHECK=1`, and invokes `prepare`/`enable`/`disable` `+` hooks; `mihomo/install-service.sh` installs the hook to `/usr/local/libexec/mihomo-tailscale-dns.sh`
- [x] `mihomo/probe-mihomo.sh` enforces `listen: 198.19.0.1:53` and direct `+.tailscale.com`/`.io` in `_dns_tunnel_check`, rejects wildcard `:53`, verifies `@198.19.0.1` and `@100.100.100.100` IPv4/IPv6, and rejects physical VPS /24 subnet or Google Brussels leaks in `_tailscale_dns_leak_check`
- [x] All 6 `mihomo -t` checks, 8 hook unit tests, and 16 probe unit tests pass with exit code 0
- [x] `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-022`), and `CHANGELOG.md` are synced; `ts-relay/` has zero modifications
- [x] Live VPS apply remains a Manager `sudo` step with zero `sudo -S` password piping

## Verification Evidence

- **Test command:** `bash /tmp/task15-suite.sh` (non-root suite covering syntax/DSP, `mihomo.service` directives, 4 preset renders + dual-stack invariants, 6x `mihomo -t`, 8 mock tests for `mihomo/tailscale-dns-hook.sh`, and 16 unit tests for `mihomo/probe-mihomo.sh` `_dns_tunnel_check` + `_tailscale_dns_leak_check`). Note: suite script checked `probe-mihomo.sh` for intentional `set -uo pipefail` DSP exception and used `\{name: via-physical,` lookahead.
- **Expected result:** `RENDER_AND_DUAL_STACK_OK`, 6/6 `test is successful`, `HOOK_UNIT_TESTS_8_OF_8_OK`, `PROBE_UNIT_TESTS_16_OF_16_OK`, `TASK15_SUITE_OK`, exit code 0.
- **Actual result:** `RENDER_AND_DUAL_STACK_OK`, 6/6 `mihomo -t` `test is successful` (`full` 3462ms incl. MMDB download, `split` 2ms, `proton` 1ms, `warp` 0ms, `example` 1ms, `ts-relay/clients/mihomo-tailscale.yaml` 43ms), `HOOK_UNIT_TESTS_8_OF_8_OK`, `PROBE_UNIT_TESTS_16_OF_16_OK`, `TASK15_SUITE_OK`. Separate checks: `CHANGELOG_HEADERS_OK` (exit 0), `git --no-pager diff --name-only ts-relay/` empty (exit 0).
- **Exit code:** 0
- **Stack-skill skip record:** root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, mihomo/mihomo.service, ts-relay/clients/*.yaml, ts-relay/ts-sni-relay.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t + shell/python unit tests used`.
- **QA Hotfix #1 (D1 SIGPIPE fix):** TDD reproduction with 2,000-line (>80 KiB) mock `ss -uln` output confirmed `BrokenPipeError: [Errno 32] Broken pipe` -> `WARN: 198.19.0.1:53 not listening after 1 checks; leaving tailscaled DNS unchanged`. After replacing both `| grep -q` pipelines with capture-then-here-string (`<<<`), `bash /tmp/task15-hotfix1.sh` passed with `HOOK_HOTFIX1_11_OF_11_OK` (exit code `0`, zero `| grep -q` pipelines remaining, M1 2,000-line `ss`/`ip` flood cases green, M2 inactive `tailscaled` skip green, M3 `--accept-dns=false` rollback green, invalid subcommand exit 2 green). `git --no-pager diff --name-only ts-relay/` empty (exit code `0`).
- **Closure gate (2026-12-25T16:03:24Z):** `bash /tmp/task15-closure-gate.sh` -> `CLOSURE_INVARIANTS_OK`, 6/6 `mihomo -t` `test is successful`, `FULL_SUITE_CLOSURE_GATE_OK`, exit code `0`. Separate checks: `CHANGELOG_HEADERS_OK` (exit `0`), `ts-relay/` diff empty (exit `0`).

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** If `mihomo.service` stops unexpectedly, `ExecStopPost=+/usr/local/libexec/mihomo-tailscale-dns.sh disable` automatically restores `/etc/mihomo/resolv.pre-tailscale.orig` and removes `198.19.0.1/32` from `lo`. Direct `+.tailscale.com`/`.io` policies prevent control-plane bootstrap deadlocks if an upstream tunnel drops.
- **Rollback plan:** `sudo systemctl stop mihomo` (auto-restores original DNS), or revert commit and run `sudo PRESET=proton bash mihomo/install-service.sh`.

---

## Execution Log & Reasoning

Created following Manager approval of Option O1 (`ADR-022`), scheduled (`2h`, deadline `2026-12-25`), and claimed into `tasks/in-progress/` via Planner MCP.

- **Renderer & Example (`mihomo/render-mihomo-config.sh`, `mihomo/config.example.yaml`):** Added `listen: 198.19.0.1:53` and direct control-plane policies (`+.tailscale.com` and `+.tailscale.io` mapped to `[1.1.1.1, 1.0.0.1]`) across all four presets with zero `8.8.8.8` and full dual-stack IPv4+IPv6 intact.
- **Lifecycle Hook (`mihomo/tailscale-dns-hook.sh`, mode `0755`):** Added DSP-compliant `prepare`/`enable`/`disable` hook (zero `2>/dev/null`, wildcard `DNS_IP` rejected, atomic writes, single original backup capture to `/etc/mihomo/resolv.pre-tailscale.orig`, safe `--accept-dns` bounce, recovery from interrupted mid-bounce, automatic restore and `lo` IP cleanup on stop).
- **Unit & Installer (`mihomo/mihomo.service`, `mihomo/install-service.sh`):** Ordered `mihomo.service` after `tailscaled.service`, kept `mihomo -t` first and `SKIP_SYSTEM_IPV6_CHECK=1`, wired `ExecStartPre=+`/`ExecStartPost=+`/`ExecStopPost=+`, and installed the hook to `/usr/local/libexec/mihomo-tailscale-dns.sh` in `install-service.sh`.
- **Probe (`mihomo/probe-mihomo.sh`):** Extended `_dns_tunnel_check()` to require `listen: 198.19.0.1:53` and direct `+.tailscale.com`/`.io` policies; added `== Tailscale Exit-Node DNS Anti-Leak (ADR-022) ==` checking `ss -uln`, rejecting wildcard `:53`, verifying `@198.19.0.1` and `@100.100.100.100` IPv4/IPv6, checking `/etc/resolv.pre-tailscale-backup.conf`, and validating `whoami.ds.akahelp.net TXT` via `_tailscale_dns_leak_check()`.
- **Living Docs & Changelog:** Updated `mihomo/README.md`, appended `ADR-022` to `mihomo/DECISIONS.md`, and appended under `CHANGELOG.md` `## [Unreleased]` -> `### Changed` via Parse-Then-Append. `ts-relay/` untouched.
- **Manager post-closure steps (not run by Hands):** Run `sudo PRESET=proton bash mihomo/install-service.sh`, then `sudo PRESET=proton bash mihomo/probe-mihomo.sh`, and re-test BrowserLeaks.
- **QA Hotfix #1 (D1):** Replaced `"$SS_BIN" -uln | grep -Eq` in `is_listener_ready()` and `"$IP_BIN" -4 addr show dev "$DNS_DEV" | grep -qF` in `cmd_disable()` inside `mihomo/tailscale-dns-hook.sh` with capture-then-here-string (`<<<`) to eliminate `SIGPIPE` (exit 141) under `set -euo pipefail` on hosts with large socket/address lists. Verified with 11/11 hook unit tests (`HOOK_HOTFIX1_11_OF_11_OK`, exit 0).
- External Brain [QA Engineer]: VERDICT: QA_PASSED (Pass 2 after Hotfix #1 D1 SIGPIPE fix; CITE: mihomo/tailscale-dns-hook.sh:61, mihomo/tailscale-dns-hook.sh:202, mihomo/render-mihomo-config.sh:404, mihomo/mihomo.service:11, mihomo/probe-mihomo.sh:340).
- External Brain [Code Reviewer]: APPROVED -> PO_REVIEW_PENDING (0 [BLOCKER], 0 [SHOULD FIX], 0 [NIT] across 9 staged files; ts-relay/ untouched; full dual-stack IPv4+IPv6 preserved).
- Manager Live Verification: sudo PRESET=proton bash mihomo/install-service.sh (active=active) + sudo PRESET=proton bash mihomo/probe-mihomo.sh (ALL-CHECKS-PASSED; @100.100.100.100 tunnel-aligned ip=146.70.230.67, 0-1ms warm ARC) + BrowserLeaks (42/42 Cloudflare Los Angeles US DNS, 146.70.230.132 IPv4, 2a0d:5600:4f:22::12 IPv6, 0 Belgium/Paris/VPS/Iran leaks).
- Manager PO Approval: Standalone 'Approved for closure' received in External Brain chat at 2026-12-25T16:01:47Z and verified standalone in Hands chat outside closure XML.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `450e4fcdb00c5e9948ba24d8a27946c64ab2e4f4`
<!-- END_GIT_DIFF -->
