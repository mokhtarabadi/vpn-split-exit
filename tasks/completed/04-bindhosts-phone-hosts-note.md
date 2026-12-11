# Task 04: document bindhosts systemless-hosts workflow for phones

**File:** `tasks/completed/04-bindhosts-phone-hosts-note.md`
**Source:** manager
**Type:** docs
**Status:** closed
**Finished:** 2026-12-11T10:15:02Z
**Submitted:** 2026-12-11T10:10:21Z
**Started:** 2026-12-11T10:10:18Z

## Goal

Document the bindhosts module workflow for phone `/system/etc/hosts` entries in `ts-relay/SETUP.md`: module link, custom-rules only, reset procedure.

## Manager's Notes

Follow-up to tasks 02-03 (closed). Verified on device 2026-12-11: editing `/system/etc/hosts` directly is impossible by design (read-only original); the gloeyisk systemless-hosts bundle works via bind mount but ships a heavy adblock list; bindhosts (https://github.com/bindhosts/bindhosts) is the maintained replacement for APatch/KernelSU/Magisk with WebUI custom rules. Accidentally enabling its default sources blocks ~22K entries; recovery is `su -c bindhosts --force-reset` (or the manager action button), then re-add custom rules.

## Local TODOs

- [x] Add bindhosts note to SETUP.md phone-hosts paragraph
- [x] Verify (grep Persian empty, no secrets, markdown intact) + lint + QA transition

## Acceptance Criteria

- [x] SETUP.md names the module link, custom-rules-only guidance, and the force-reset recovery
- [x] No Persian chars, no secrets touched

## Verification Evidence

- **Test command:** grep -rPn '[\x{0600}-\x{06FF}]' ts-relay/SETUP.md; git --no-pager status --short
- **Expected result:** no Persian output; only intended files modified/untracked
- **Actual result:** grep Persian empty; worktree shows SETUP.md + CHANGELOG.md modified (plus a foreign .gitignore hunk from another session, left untouched per parallel-session isolation) and the new task file untracked.
- **Exit code:** 0

## Definition of Done

- [ ] `lint_task_file` passes on the active task file
- [ ] `CHANGELOG.md` updated via Parse-Then-Append (docs note under existing section, no new header)

## Risk & Rollback

- **Risk:** Docs-only; none.
- **Rollback plan:** Revert the SETUP.md hunk.

---

## Execution Log & Reasoning

Docs-only follow-up to closed tasks 02-03; no code or secrets touched.

QA 2026-12-11: QA_PASSED (accuracy, recovery, no secrets, hygiene). Review 2026-12-11: approved, PO_REVIEW_PENDING (F1-F3, no issues).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `a01822e5a0dfd80d7f030e66d20937b421f38458`
<!-- END_GIT_DIFF -->
