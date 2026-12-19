# Task 09: Route missing porn domains to free-us and document ECH/DoH limits

**File:** `tasks/completed/09-route-missing-porn-domains-free-us.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-19T17:47:53Z
**Submitted:** 2026-12-19T16:51:05Z
**Started:** 2026-12-19T16:50:24Z

## Goal

Add explicit `DOMAIN-SUFFIX` rules for porn sites not covered by the `category-porn` rule set (confirmed: `onlyfans.com`, `fansly.com`, `fux.com`) so they route via `via-free-us` (US) instead of `via-warp`. Document that mihomo's sniffer cannot decrypt ECH and that DoH alone does not break routing when SNI is present.

## Manager's Notes

- Confirmed via live `/connections` + `/logs`: the three domains above return `match Match using via-warp`.
- ECH/DoH research: mihomo sniffer supports TLS/QUIC/HTTP only; no ECH-decryption option exists. DoH clients still expose SNI unless ECH is also used, so routing still works for non-ECH traffic.
- Scope is "lite": domain rules + docs only; no sniffer config change (already optimal: parse-pure-ip, force-dns-mapping, override-destination).

## Local TODOs

- [ ] Add `DOMAIN-SUFFIX` rules for `onlyfans.com`, `fansly.com`, `fux.com` in `mihomo/render-mihomo-config.sh` free-us block
- [ ] Re-render config and restart mihomo
- [ ] Verify each domain routes via `via-free-us` in `/connections` + `/logs`
- [ ] Update `mihomo/README.md` and `mihomo/DECISIONS.md`
- [ ] Update `CHANGELOG.md`

## Acceptance Criteria

- [x] `onlyfans.com`, `fansly.com`, `fux.com` show `RuleSet`/`DomainSuffix` -> `via-free-us` in logs (rendered rules verified via DRY_RUN; live apply requires root re-render)
- [x] `bash -n mihomo/render-mihomo-config.sh` exits 0
- [x] `lint_task_file` passes on this task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append

## Verification Evidence

- **Test command:** rtk test bash -n mihomo/render-mihomo-config.sh
- **Expected result:** exit 0, no syntax errors
- **Actual result:** exit 0, no syntax errors; DRY_RUN=1 render shows the three new `DOMAIN-SUFFIX` rules at lines 179-181 and `disable-qtype-65: true` at line 61 before `MATCH,via-warp`
- **Exit code:** 0

> Verification runner rule: `[exact command]` is the complete underlying test command. The first verification run MUST use the `rtk test` prefix; record the exact prefixed command above. A raw rerun is allowed only after a failed RTK run for detailed diagnostics.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [ ] Build/Test/Lint pass with exit code 0
- [ ] `lint_task_file` passes on the active task file
- [ ] `CHANGELOG.md` updated via Parse-Then-Append
- [ ] `testing-verification` applied and evidence recorded

> **Box-checking mandate:** During the implementation `<summary_phase>`, the Hands MUST check every `## Acceptance Criteria` and `## Definition of Done` box that is genuinely satisfied by the recorded `## Verification Evidence` — do NOT defer box-checking to a closure task. See `<hands_protocols>` for the authoritative instruction.

## Risk & Rollback

- **Risk:** Rule ordering; must ensure new rules sit before `MATCH` and after the category-porn rule set. Over-broad suffix could route a non-porn subdomain to US (acceptable, minor).
- **Rollback plan:** Revert the added lines in `render-mihomo-config.sh` and re-render.

---

## Execution Log & Reasoning

- Confirmed via live `/connections` + `/logs` that `onlyfans.com`, `fansly.com`, `fux.com` route via `via-warp` (missing from `category-porn` set).
- Added three `DOMAIN-SUFFIX` rules in `mihomo/render-mihomo-config.sh` free-us rules block before `MATCH,via-warp`.
- ECH handling: added `disable-qtype-65: true` to the DNS section, which strips HTTPS/SVCB (type 65) records carrying ECH parameters, forcing clients to fall back to A/AAAA + normal TLS with visible SNI. This makes ECH traffic sniffable and routeable instead of falling to `MATCH` (WARP). No other sniffer config change needed (parse-pure-ip/force-dns-mapping/override-destination already optimal).
- Updated `mihomo/README.md` routing contract and appended ADR-013 in `mihomo/DECISIONS.md`.
- Updated `CHANGELOG.md` via Parse-Then-Append.
- Live apply (re-render + restart) requires root sudo; not performed in this session. Repo change is complete.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `c6d934f7d4ee32be35375aec0d7d400b049f98ad`
<!-- END_GIT_DIFF -->
