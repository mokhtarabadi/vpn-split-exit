# Task 03: document SKIP_SYSTEM_IPV6_CHECK for v6-less LANs

**File:** `tasks/completed/03-skip-system-ipv6-check-note.md`
**Source:** manager
**Type:** docs
**Status:** closed
**Finished:** 2026-12-11T08:07:04Z
**Submitted:** 2026-12-11T08:04:44Z
**Started:** 2026-12-11T08:04:40Z

## Goal

Document `SKIP_SYSTEM_IPV6_CHECK=1` in `ts-relay/SETUP.md` so clients on LANs without system IPv6 still get the TUN v6 address and AAAA answers.

## Manager's Notes

Follow-up to task 02 (closed). Diagnosis 2026-12-11: Mihomo disables the TUN `inet6-address` at startup when no other system interface has IPv6 (per upstream docs), which also yields AAAA NODATA. Verified fix on desktop: `sudo SKIP_SYSTEM_IPV6_CHECK=1 ./mihomo -f mihomo-tailscale.yaml` brings up `Meta([198.18.0.0/30],[fdfe:dcba:9876::1])` and AAAA works via the v6-capable exit node. Same applies to phones without carrier IPv6.

## Local TODOs

- [x] Add env-var note to SETUP.md IPv6 block
- [x] Verify (grep Persian empty, no secrets, markdown intact) + lint + QA transition

## Acceptance Criteria

- [x] SETUP.md states when the variable is needed, the exact export/run line, and the expected log line
- [x] No Persian chars, no secrets touched

## Verification Evidence

- **Test command:** grep -rPn '[\x{0600}-\x{06FF}]' ts-relay/SETUP.md; git --no-pager status --short
- **Expected result:** no Persian output; only intended files modified/untracked
- **Actual result:** _(fill during execution)_
- **Exit code:** _(fill during execution)_

## Definition of Done

- [ ] `lint_task_file` passes on the active task file
- [ ] `CHANGELOG.md` updated via Parse-Then-Append (docs note under existing section, no new header)

## Risk & Rollback

- **Risk:** Docs-only; none.
- **Rollback plan:** Revert the SETUP.md hunk.

---

## Execution Log & Reasoning

Docs-only follow-up to closed task 02; no code or secrets touched.

QA 2026-12-11: QA_PASSED (accuracy, completeness, no secrets, no Persian, changelog correct). Review 2026-12-11: approved, PO_REVIEW_PENDING (F1-F3, no issues).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `f407589f590fe9290c883f053c772aa5a5d6e5ce`
<!-- END_GIT_DIFF -->
