# Task 01: Init governance, gitignore, git and public repo without creds

**File:** `tasks/completed/01-init-governance-git-public-repo.md`
**Source:** manager
**Type:** feature
**Status:** closed
**Finished:** 2026-12-09T09:19:01Z
**Started:** 2026-12-09T09:17:56Z

## Goal

Prepare this explorer VPN split-exit project for a safe public GitHub repo: apply governance baseline, ignore secrets and binaries, init git, create a public repo with zero credentials pushed. User will push manually.

## Manager's Notes

Goal accepted: "explorer project, create task, full apply and init $governance and init gitingore make sure proton config does not place at git, also init it as git, and at end create a repo public (no creds pushed make sure) and close task auto brain mode. and i will push". Manual mode (no cognitive-mode.json, failsafe manual), so no brain_turn. User pushes; Hands never push.

## Local TODOs

- [x] Explore project and record secrets/risks
- [x] Apply governance baseline (AGENTS.md, conventions, slice docs, opencode.json, README, CHANGELOG)
- [x] Write .gitignore covering proton.conf, secrets, binaries, zips, runtime state
- [x] git init + verify proton.conf ignored + shell syntax check
- [x] Create public GitHub repo without pushing creds
- [x] Verify clean and hand off for user push

## Acceptance Criteria

- [x] Governance files exist: AGENTS.md, docs/conventions.md, opencode.json, root README.md, CHANGELOG.md, slice README/DECISIONS
- [x] .gitignore excludes proton/proton.conf, *.zip, staging binary, secrets, runtime state; `git check-ignore` proves it
- [x] `git init` done, `git status` shows clean safe set, no PrivateKey content in tracked set
- [x] Public GitHub repo created, no push of creds by Hands (user pushes)
- [x] Shell scripts pass `bash -n`, verification evidence recorded

## Verification Evidence

- **Test command:** rtk test bash -n proton/render-config.sh proton/up.sh proton/down.sh proton/install-service.sh proton/status.sh proton/probe-egress.sh usque/usque-up.sh usque/usque-down.sh usque/install-root.sh usque/probe-split.sh usque/finish-root.sh usque/smoke-root.sh usque/run-as-root.sh
- **Expected result:** all scripts syntax OK, exit 0
- **Actual result:** RTK verdict pass, collapsed output, exit 0; follow-up `bash -n proton/*.sh usque/*.sh` printed SYNTAX_OK; `git check-ignore -v proton/proton.conf` matched `.gitignore:2:proton/proton.conf`; `git ls-files --others --exclude-standard` lists 33 safe paths with no proton.conf, zips, or binary; repo `mokhtarabadi/vpn-split-exit` visibility PUBLIC
- **Exit code:** 0

## Definition of Done

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

> **Box-checking mandate:** During the implementation `<summary_phase>`, the Hands MUST check every `## Acceptance Criteria` and `## Definition of Done` box that is genuinely satisfied by the recorded `## Verification Evidence` — do NOT defer box-checking to a closure task. See `<hands_protocols>` for the authoritative instruction.

## Risk & Rollback

- **Risk:** proton.conf with WireGuard PrivateKey pushed to public repo; binary/zip bloat; upstream staging README overwritten.
- **Rollback plan:** git rm --cached if mis-added (no commit by Hands); regenerate proton.conf from Proton panel; `git status` + `git check-ignore -v` re-verify before user push.

---

## Execution Log & Reasoning

Assumption A1: repo name `vpn-split-exit` under `mokhtarabadi` (no collision in `gh repo list`); rename is cheap before first push.
Assumption A2: manual mode active (no .opencode/cognitive-mode.json), so no brain_turn; task stays file-driven.
Assumption A3: staging/usque binary + zips excluded from git (download via release + checksums.txt); upstream staging/README.md kept as-is.
MODE: MANUAL (supervised approvals) — no brain_turn while lock active.
Context-Map: exempt (class C: task-create, no planning turn).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `89e7f02c60ee64c88ec8cca012d98308746c1234`
<!-- END_GIT_DIFF -->
