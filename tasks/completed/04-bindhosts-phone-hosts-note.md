# Task 04: document bindhosts systemless-hosts workflow for phones

**File:** `tasks/qa/04-bindhosts-phone-hosts-note.md`
**Source:** manager
**Type:** docs
**Status:** in-progress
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

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 72604f6..b383f1a 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -9,6 +9,7 @@
 - SSH reply-path fix: `usque/ssh-link.sh` + `usque/usque-ssh-link.service` (sport-22 mark `0x2` → table 101 via physical gateway; covers new/roaming peer IPs that on-connect peer pins miss; ADR-003).
 - ts-relay slice: `ts-relay/` SNI relay (443-only, table 100/mark `0x1`) + `clients/` Mihomo yamls + `server/` Xray Hysteria2 (secrets as placeholders, ADR-001/002).
 - ts-relay docs: `SETUP.md` notes `SKIP_SYSTEM_IPV6_CHECK=1` for clients on v6-less LANs (forces TUN v6 + AAAA via the v6-capable exit node).
+- ts-relay docs: `SETUP.md` names the bindhosts module for phone hosts entries (custom rules only, force-reset recovery).

 ### Changed

diff --git a/ts-relay/SETUP.md b/ts-relay/SETUP.md
index 94a086e..64645a3 100644
--- a/ts-relay/SETUP.md
+++ b/ts-relay/SETUP.md
@@ -136,6 +136,14 @@ which uses the phone OS DNS — so the phone needs `/system/etc/hosts` entries
 (root) pointing controlplane/login/derp1-3 at the forwarder IP. The `hosts:`
 block in `mihomo-tailscale.yaml` only affects app DNS, kept in sync anyway.
 After changing hosts, wipe stale tsnet state and log in fresh.
+Editing `/system/etc/hosts` directly never works (read-only original); use a
+systemless-hosts module that bind-mounts its own file over it — current pick
+is [bindhosts](https://github.com/bindhosts/bindhosts) (APatch/KernelSU/Magisk,
+WebUI for custom rules). Add ONLY the five forwarder lines as custom rules and
+skip its adblock sources. If default sources get enabled by accident (tens of
+thousands of blocked entries), recover with `su -c bindhosts --force-reset`
+(or the manager action button), then re-add the custom rules and verify with
+`tail /system/etc/hosts`.

 ## 3. Client (Mihomo) - OPTIMIZED for Iran
```
<!-- END_GIT_DIFF -->
