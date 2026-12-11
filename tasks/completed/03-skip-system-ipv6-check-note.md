# Task 03: document SKIP_SYSTEM_IPV6_CHECK for v6-less LANs

**File:** `tasks/qa/03-skip-system-ipv6-check-note.md`
**Source:** manager
**Type:** docs
**Status:** in-progress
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

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index b7ef6a8..e911d3a 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -8,3 +8,4 @@
 - Safe-public-repo prep: `.gitignore` covering `proton/proton.conf`, secrets, binaries, zips, runtime state; `proton/proton.conf.example` redacted template.
 - SSH reply-path fix: `usque/ssh-link.sh` + `usque/usque-ssh-link.service` (sport-22 mark `0x2` → table 101 via physical gateway; covers new/roaming peer IPs that on-connect peer pins miss; ADR-003).
 - ts-relay slice: `ts-relay/` SNI relay (443-only, table 100/mark `0x1`) + `clients/` Mihomo yamls + `server/` Xray Hysteria2 (secrets as placeholders, ADR-001/002).
+- ts-relay docs: `SETUP.md` notes `SKIP_SYSTEM_IPV6_CHECK=1` for clients on v6-less LANs (forces TUN v6 + AAAA via the v6-capable exit node).
diff --git a/ts-relay/SETUP.md b/ts-relay/SETUP.md
index 390b280..94a086e 100644
--- a/ts-relay/SETUP.md
+++ b/ts-relay/SETUP.md
@@ -20,6 +20,12 @@
 > `dns.ipv6:true`, `fake-ip-range6`, TUN `inet6-address` + `::/0` route) —
 > Tailscale/exit-node carry v6 end-to-end. `mihomo-client.yaml` (Hysteria2)
 > stays `ipv6:false` (upstream SOCKS5 has no IPv6).
+> If the client machine itself has no IPv6 on any interface (common on
+> v4-only LANs and carriers), Mihomo disables the TUN v6 address at
+> startup — the log shows `Meta([198.18.0.0/30],[])` and AAAA queries
+> return NODATA. Force it on (exit node supplies real v6 upstream):
+> `sudo SKIP_SYSTEM_IPV6_CHECK=1 ./mihomo -f mihomo-tailscale.yaml`.
+> Healthy log line: `Meta([198.18.0.0/30],[fdfe:dcba:9876::1])`.

 This document describes: an Xray server (Hysteria2/QUIC UDP) forwarding all traffic
 to an upstream SOCKS5, and two Mihomo (Clash Meta) client configs in full TUN mode.
```
<!-- END_GIT_DIFF -->
