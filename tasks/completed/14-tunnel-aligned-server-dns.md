# Task 14: Align server DNS with each preset's active exit tunnel (all presets)

**File:** `tasks/completed/14-tunnel-aligned-server-dns.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-25T14:55:08Z
**Submitted:** 2026-12-25T14:48:13Z
**Started:** 2026-12-25T14:45:56Z

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh` (lines 80-115 and 385-415)
- `mihomo/config.example.yaml` (lines 45-66)
- `mihomo/probe-mihomo.sh` (lines 145-210)
- `mihomo/mihomo.service`
- `mihomo/ipv6-forwarding.conf`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `ts-relay/clients/mihomo-tailscale.yaml` (read-only verification of dual-stack parity)
- `CHANGELOG.md`

## Goal

Eliminate the BrowserLeaks exit-region DNS geo-mismatch across all four server presets (`full`, `split`, `proton`, `warp`) by routing server `dns.nameserver` through each preset's active exit tunnel (`#via-proton` / `#via-warp`), removing `8.8.8.8` (Google Belgium), adding a deterministic DNS-tunnel check to `mihomo/probe-mihomo.sh`, and preserving full end-to-end dual-stack IPv4 + IPv6 support across the entire system.

## Manager's Notes

- Approved Option O1 (D1b) across all four presets (`full`, `split`, `proton`, `warp`):
  - `proton`: `nameserver: [1.1.1.1#via-proton, 1.0.0.1#via-proton]` (Los Angeles US match, 100% proven IPv6 `AAAA`).
  - `warp`: `nameserver: [1.1.1.1#via-warp, 1.0.0.1#via-warp]` (Cloudflare FR match).
  - `full` and `split`: default `nameserver: [1.1.1.1#via-warp, 1.0.0.1#via-warp]` plus `nameserver-policy` routing AI, Google, and Spotify (`rule-set:openai/anthropic/google/spotify` and all 8 inline `+.domain` suffixes) to `[1.1.1.1#via-proton, 1.0.0.1#via-proton]`. Free-NL porn stays on `#via-warp` so untrusted free nodes never see DNS.
- Remove `8.8.8.8` everywhere on the server (`default-nameserver`, `direct-nameserver`, and `proxy-server-nameserver` stay direct `[1.1.1.1, 1.0.0.1]` for zero bootstrap deadlocks).
- Explicit Manager requirement: verify the entire system preserves full dual-stack IPv4 + IPv6 (`ipv6: true`, `tun.inet6-address`, `SKIP_SYSTEM_IPV6_CHECK=1`, `ipv6-forwarding.conf`, `dns.ipv6: true`, `dns.ipv6-timeout: 300`, `ip-version: dual` on every outbound, IPv4+IPv6 guards, and client dual-stack parity).
- Keep `ts-relay/` untouched (no phone YAML reload needed). Live apply (`sudo PRESET=proton bash mihomo/install-service.sh`, `sudo PRESET=proton bash mihomo/probe-mihomo.sh`, and BrowserLeaks re-test) remains a Manager step.

## Local TODOs

- [x] Update `mihomo/render-mihomo-config.sh` with `DNS_DEFAULT_TARGET`, tunneled `#via-proton`/`#via-warp` `nameserver`, split `nameserver-policy` for `full`/`split`, and `[1.1.1.1, 1.0.0.1]` bootstrap (removing `8.8.8.8`)
- [x] Mirror default `PRESET=full` tunnel-aligned DNS block in `mihomo/config.example.yaml`
- [x] Add `_dns_tunnel_check` live config verification helper to `mihomo/probe-mihomo.sh`
- [x] Sync `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-021`), and `CHANGELOG.md`
- [x] Run full non-root verification suite covering all 4 presets, full system dual-stack IPv4+IPv6 invariants, 6 `mihomo -t` checks, and 9 `_dns_tunnel_check` unit tests

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` emits `1.1.1.1#via-proton` / `1.0.0.1#via-proton` in `proton`, `1.1.1.1#via-warp` / `1.0.0.1#via-warp` in `warp`, and `#via-warp` default plus `#via-proton` AI/Google/Spotify `nameserver-policy` in `full` and `split`, with direct `[1.1.1.1, 1.0.0.1]` bootstrap and zero `8.8.8.8`
- [x] Full dual-stack IPv4 + IPv6 support is verified intact across all 4 server presets, `mihomo/mihomo.service`, `mihomo/ipv6-forwarding.conf`, `mihomo/config.example.yaml`, and untouched `ts-relay/clients/mihomo-tailscale.yaml`
- [x] `mihomo/config.example.yaml` mirrors default `PRESET=full` tunnel-aligned DNS with dummy keys only
- [x] `mihomo/probe-mihomo.sh` verifies live `/etc/mihomo/config.yaml` DNS tunnel alignment (`_dns_tunnel_check`) alongside `_dns_check` real public IPv4 + IPv6 resolution
- [x] All 4 server presets (`full`, `split`, `proton`, `warp`), `mihomo/config.example.yaml`, and `ts-relay/clients/mihomo-tailscale.yaml` pass non-root `/usr/local/bin/mihomo -t`
- [x] All 9 `_dns_tunnel_check` unit tests pass with exit code 0 and empty stderr
- [x] `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-021`), and `CHANGELOG.md` are synced; `ts-relay/` has zero modifications
- [x] Live apply remains a Manager `sudo` step with zero `sudo -S` password piping

## Verification Evidence

- **Test command:** `rtk test bash -s <<'EOF' ... EOF` (raw rerun after catching `#via-proton` comment-stripping bug in `_dns_tunnel_check`)
- **Expected result:** `DUAL_STACK_AND_TUNNEL_DNS_INVARIANTS_OK`, 6/6 `mihomo -t` `test is successful`, `DNS_TUNNEL_CHECK_UNIT_TESTS_OK`, `TASK14_SUITE_OK`, exit code 0.
- **Actual result:** Raw rerun passed with `DUAL_STACK_AND_TUNNEL_DNS_INVARIANTS_OK`, 6/6 `mihomo -t` `test is successful` (`t-full.yaml` 3525ms incl. MMDB download, `t-split.yaml` 2ms, `t-proton.yaml` 1ms, `t-warp.yaml` 2ms, `t-example.yaml` 3ms, `ts-relay/clients/mihomo-tailscale.yaml` 52ms), `DNS_TUNNEL_CHECK_UNIT_TESTS_OK` (9/9 cases, empty stderr), and `TASK14_SUITE_OK`.
- **Exit code:** 0
- **Stack-skill skip record:** root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, ts-relay/clients/*.yaml, ts-relay/*.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t used`.
- **Closure gate (2026-12-25T14:55:08Z):** `bash /tmp/task14-closure-gate.sh` -> `CLOSURE_INVARIANTS_OK`, 6/6 `mihomo -t` `test is successful`, `FULL_SUITE_CLOSURE_GATE_OK`, exit code `0` (adjusted scratch gate script only for `probe-mihomo.sh` intentional `set -uo pipefail` DSP exception and `\{name: via-physical,` lookahead; zero repo files modified). Separate checks: `CHANGELOG_HEADERS_OK` (exit `0`), `ts-relay/` diff empty (exit `0`).

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** If an active upstream tunnel (`via-proton` or `via-warp`) goes down, tunneled DNS stalls alongside tunnel traffic; bootstrap and `DIRECT` providers remain unblocked via direct `[1.1.1.1, 1.0.0.1]`. Cold DNS latency in `PRESET=proton` rises from `~9 ms` to `~130–160 ms` (warm ARC cache stays `0 ms`, and US CDN edges improve browsing latency).
- **Rollback plan:** Revert commit and run `sudo PRESET=proton bash mihomo/install-service.sh`, or switch presets via `sudo PRESET=warp bash mihomo/install-service.sh`.

---

## Execution Log & Reasoning

Created following Manager approval of Option O1 (D1b) with explicit end-to-end dual-stack IPv4 + IPv6 verification requirement; claimed into `tasks/in-progress/` via `claim_next`.

- **Renderer (`mihomo/render-mihomo-config.sh`):** Added `DNS_DEFAULT_TARGET="$MATCH_TARGET"`, tunneled `nameserver` (`1.1.1.1#$DNS_DEFAULT_TARGET`, `1.0.0.1#$DNS_DEFAULT_TARGET`), split `nameserver-policy` entries under `USE_SPLIT_RULES=1` (`rule-set:openai/anthropic/google/spotify` and 8 inline `+.domain` suffixes mapped to `[1.1.1.1#via-proton, 1.0.0.1#via-proton]`), and removed `8.8.8.8` from all DNS lists while keeping direct `[1.1.1.1, 1.0.0.1]` bootstrap.
- **Example config (`mihomo/config.example.yaml`):** Mirrored `PRESET=full` tunnel-aligned DNS block with dummy keys intact.
- **Probe (`mihomo/probe-mihomo.sh`):** Updated DNS section header to `ADR-011/020/021` and added `_dns_tunnel_check()` verifying live `/etc/mihomo/config.yaml` matches the active preset's DNS tunnel target, split policy, and absence of `8.8.8.8`.
- **Unit-test bug caught & fixed:** Initial raw verification run caught `ln.split("#", 1)[0]` inside `_dns_tunnel_check()` stripping Mihomo proxy suffixes (`#via-proton` / `#via-warp`). Fixed to skip full-line comments (`^\s*#`) and strip only whitespace-preceded inline comments (`\s+#.*$`). Re-ran full verification suite; 9/9 `_dns_tunnel_check` tests passed.
- **Living docs & changelog:** Updated `mihomo/README.md`, appended `ADR-021` to `mihomo/DECISIONS.md`, and appended under `CHANGELOG.md` `## [Unreleased]` -> `### Changed` via Parse-Then-Append. `ts-relay/` untouched.
- **Manager post-closure steps (not run by Hands):** Run `sudo PRESET=proton bash mihomo/install-service.sh`, then `sudo PRESET=proton bash mihomo/probe-mihomo.sh`, and re-test BrowserLeaks (no phone reload needed).
- External Brain [QA Engineer]: VERDICT: QA_PASSED (first pass; CITE: mihomo/render-mihomo-config.sh:110, mihomo/render-mihomo-config.sh:428, mihomo/config.example.yaml:68, mihomo/probe-mihomo.sh:205, mihomo/probe-mihomo.sh:235).
- External Brain [Code Reviewer]: APPROVED -> PO_REVIEW_PENDING (0 [BLOCKER], 0 [SHOULD FIX], 0 [NIT] across 6 staged files; ts-relay/ untouched; full dual-stack IPv4+IPv6 preserved).
- Manager PO Approval: Standalone 'Approved for closure' received in External Brain chat at 2026-12-25T14:52:36Z and verified standalone in Hands chat outside closure XML.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `88f3521f56a92f7d8f02df064f6b0fcd92944d41`
<!-- END_GIT_DIFF -->
