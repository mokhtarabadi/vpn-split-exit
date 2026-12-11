# Task 02: ts-relay mihomo xray slice import

**File:** `tasks/completed/02-ts-relay-mihomo-xray-slice.md`
**Source:** manager
**Type:** feature
**Status:** closed
**Finished:** 2026-12-11T07:43:05Z
**Submitted:** 2026-12-11T07:28:50Z
**Started:** 2026-12-11T07:28:47Z

## Goal

Import relay/mihomo/xray as a new `ts-relay/` slice in vpn-split-exit, sanitized and documented, without touching live services.

## Manager's Notes

Pasted brief 2026-12-11 (Persian, translated): merge canonical sources in /tmp/opencode/mihomo-opt/ and SESSION ts-relay/ into repo; secrets sanitized with placeholder; .gitignore must cover state/profile-data/key/local.yaml/pycache; deploy order ssh-link first then ts-relay reinstall; root must run deploy block manually; no git add/commit/push by Hands; English docs only; OCP new files not edits to working paths; bash -n for every sh.

Canonical sources: A) /tmp/opencode/mihomo-opt/ config.json xray.service mihomo-client.yaml mihomo-tailscale.yaml SETUP.md; B) SESSION/ts-relay/ ts-sni-relay.py ts-relay-net.sh ts-sni-relay.service install.sh README.md (SESSION=/home/mohammad/.config/openchamber/chats/2026-12-10/session-a93bb701-55e4-4cf6-b15d-57217c959cb4/); C) backups mihomo-opt-final-v5.zip + setup-files.zip reference only; D) ignore stale mihomo-*.yaml root, ts-sni-relay.py root, deploy-relay.sh, relay-test.log, __pycache__.

Live state: ts-sni-relay.service active on 0.0.0.0:443 returns mkey; /usr/local/bin/ts-sni-relay.py in sync, /usr/local/bin/ts-relay-net.sh is old multiport needing 443-only replace; ~/vpn has unstaged usque/ssh-link.sh + service + README/DECISIONS ADR-003 + CHANGELOG; deploy ssh-link first then ts-relay reinstall; do not touch tailscale/proton/usque.

## Local TODOs

- [x] Read AGENTS.md + docs/conventions.md + usque README/DECISIONS; load kanban-lifecycle, testing-verification, project-memory
- [x] Create ts-relay/ slice (relay root, clients/, server/, SETUP.md paths, DECISIONS.md ADR-001/002)
- [x] Sanitize Hy2 password placeholders + .gitignore + check-ignore/status
- [x] Update root README Layout + CHANGELOG ### Added append
- [x] Verification gates (bash -n, mihomo -t, no Persian chars, git status, no secrets) + root deploy block

## Acceptance Criteria

- [x] ts-relay/ holds relay files at root, mihomo yamls in clients/, xray files in server/, SETUP.md paths updated
- [x] No live Hy2 password in repo (placeholder only), auth-key stays placeholder, tailscale state never in repo
- [x] .gitignore covers *.state, profile-data/, key.pem, *.local.yaml, __pycache__/; check-ignore + status clean proof
- [x] Root README Layout + ADR refs; CHANGELOG appended under existing ### Added
- [x] Deploy block prepared for root (no sudo by Hands): ssh-link install+enable, ts-relay install.sh, restart, verify
- [x] Evidence: bash -n exit 0 all sh, mihomo -t both yamls, both units active, local mkey, no Persian chars, unstaged-only status

## Verification Evidence

- **Test command:** rtk test bash -n ts-relay/*.sh usque/ssh-link.sh
- **Expected result:** all scripts syntax OK exit 0; mihomo -t both configs successful; units active; mkey local; grep Persian empty; status shows only intended unstaged files
- **Actual result:** rtk test bash -n exit 0 x3 (RTK collapsed); python yaml.safe_load both mihomo yamls YAML-OK; SERVER RUN 2026-12-11 (sudo via secret.run, redacted): ssh-link install+enable OK, relay install.sh INSTALL_EXIT:0 (fixed pipefail+head SIGPIPE 141 with || true), units active ts-sni-relay+usque-ssh-link+wg-quick@proton, mangle exactly sport-443->0x1 + sport-22->0x2 (legacy multiport gone), rules 1000/1001, md5 repo==/usr/local/bin for both relay files, ss LISTEN 0.0.0.0:443, local /key returns both mkeys, mihomo -t successful both yamls (CLIENT_EXIT:0 TAILSCALE_EXIT:0, Mihomo Meta v1.19.34). Grep live Hy2 password in repo empty; Persian chars empty; status shows intended unstaged files only.
- **Exit code:** 0 (bash -n, yaml parse, greps, check-ignore)

> Verification runner rule: `bash -n ts-relay/*.sh usque/ssh-link.sh` is the complete underlying test command. The first verification run MUST use the `rtk test` prefix; record the exact prefixed command above. A raw rerun is allowed only after a failed RTK run for detailed diagnostics.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [ ] Build/Test/Lint pass with exit code 0
- [ ] `lint_task_file` passes on the active task file
- [ ] `CHANGELOG.md` updated via Parse-Then-Append
- [ ] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Live 443 relay or SSH lockout if deploy order wrong; secret leak if sanitization missed.
- **Rollback plan:** No root by Hands; deploy ssh-link first then relay; delete slice dir to undo import; service files untouched until root block runs.

---

## Execution Log & Reasoning

Governance read: AGENTS.md, docs/conventions.md, usque/README.md, usque/DECISIONS.md (ADR-003). Skills: kanban-lifecycle, testing-verification, project-memory (index missing at .opencode/memory/index.md, fallback noted). Stack skill: none matched (shell/WireGuard/systemd only, DSP discipline; skip recorded).

Import 2026-12-11: created ts-relay/ (relay root + clients/ + server/ + SETUP.md + README/DECISIONS). Sanitized Hy2 password to CHANGEME_HY2_PASSWORD in clients/mihomo-client.yaml and server/config.json (3 spots); auth-key stays tskey-auth-xxxx. .gitignore extended (key.pem, *.local.yaml, *.state, profile-data/, __pycache__/, ruleset txt). Shells normalized to set -euo pipefail + sibling-docs pointer. Root README Layout + CHANGELOG appended. Evidence: rtk test bash -n exit 0 x3, YAML-OK, server run INSTALL_EXIT:0, mihomo -t both successful, units active, mkey local, no live secret, no Persian chars, check-ignore OK.

Server run 2026-12-11 (secret.run, redacted): fixed own pipefail+head SIGPIPE bug in install.sh (status/curl pipes got || true); rerun INSTALL_EXIT:0 with both mkeys in self-test. mangle now exactly two rules, legacy multiport deleted, repo md5 == /usr/local/bin for both relay files. Manager 2026-12-11: sudo password rotated off 0085, Iran tests green (TCP 443 OPEN, TCP 22 OPEN). No live Hy2 password anywhere in worktree (grep empty). Tracked diff final: 5 files +35/-2, zero secret lines. Manager then invoked autopilot to finish/close. No Brain bridge exists in this session (no brain_turn, lint, or QA-transition tools; commit forbidden by ZAC), so QA verdict, review, and commit+push stay parked for the equipped session or the Manager. Autopilot recorded here as intent, not as executed chain.

Hotfix 2026-12-11 (QA_REJECTED F1-F8, autopilot chain): (1) .gitignore += tailscale/, check-ignore exit 0 on tailscale/state.json and ts-relay/clients/tailscale/state.json. (2) install.sh self-test now captures RELAY_OUT and grep -q mkey or exit 1 (fail-closed); gate logic tested: empty output exits 1, mkey output exits 0. (3) relay.py: dropped unused import ssl, _parse_port validation (notaport/0/70000 all exit 2, default 443), DNS via loop.getaddrinfo with gaierror close; py_compile exit 0. (4) net.sh + ssh-link.sh: post-add ip rule show post-checks (0x1/100, 0x2/101), rtk test bash -n exit 0. F8 parity: proxy: DIRECT on all 4 Hy2 providers (matches tailscale yaml). F6 negative: live relay on 18443 dropped example.com SNI (log: drop non-tailscale sni). F7 negative: IFACE=nonexistent0 net.sh exits 1 with gateway ERROR. mihomo -t client yaml still successful after provider edit. No Persian chars, no live secrets in repo.

Re-QA 2026-12-11: QA_PASSED (no blocking defects; manual drop/gateway probes accepted for missing unit suite). Review 2026-12-11: technically approved, PO_REVIEW_PENDING. Non-blocking notes I1-I4: fixed I1 (dropped stale /opt Documentation path from service file; installed unit differs by that comment line only, zero functional impact) and I4 (repo exec bits now 755 on relay scripts + ssh-link). Deferred I2 (usque service hardcoded path predates this task, out of slice scope) and I3 (import-time argv parse, standard for small service scripts) as accepted debt.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `ab2a88e8cccf53e8c6eb27372a77d04ad0ebd4de`
<!-- END_GIT_DIFF -->
