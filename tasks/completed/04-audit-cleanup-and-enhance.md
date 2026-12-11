# Task 04: Audit, cleanup, and enhance vpn-split-exit slices

**File:** `tasks/completed/04-audit-cleanup-and-enhance.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-11T08:28:30Z
**Submitted:** 2026-12-11T08:14:18Z
**Started:** 2026-12-11T08:13:04Z

## Source Context

## Goal

Audit `proton/`, `usque/`, `ts-relay/`, and `staging/` against latest upstream docs (`usque` v4.2.1, Mihomo, Xray-core) and project conventions (`docs/conventions.md`), remove unnecessary/redundant artifacts, and apply targeted reliability enhancements.

## Manager's Notes

- Direct ad-hoc request: understand the project, search web for latest docs, audit if everything is really needed, clean up, and enhance.
- Manager selected full repo audit first, then present plan before editing, tracked in `tasks/backlog/`.

## Local TODOs

- [x] Inspect all slices (`proton/`, `usque/`, `ts-relay/`, `staging/`) and living folder docs
- [x] Verify upstream docs via `blowsh` (`usque` v4.2.1, Mihomo `tailscale`/`hysteria2`/`dns`, Xray-core `hysteria` v2)
- [x] Get Manager approval on the cleanup & enhancement plan
- [x] Execute approved cleanup and enhancements
- [x] Run `bash -n` and `python3 -m py_compile` verification (`rtk test`)

## Acceptance Criteria

- [x] Every shell script complies with DSP (`set -euo pipefail` and `# Sibling Docs:` header)
- [x] Redundant/obsolete bootstrap or duplicate probe scripts are cleaned up or clearly scoped
- [x] `usque/` hook and service bugs/gaps (`usque-up.sh` default-route grep, `install-root.sh` ssh-link integration, `usque-ssh-link.service` path, stale Spotify comments) are resolved
- [x] `ts-relay/` double net-script call and any stale `mihomo-tailscale.yaml` / `SETUP.md` notes are cleaned up
- [x] All edited scripts pass `bash -n` and `ts-sni-relay.py` passes `py_compile`

## Verification Evidence

- **Test command:** `rtk test bash -n proton/*.sh usque/*.sh ts-relay/*.sh && python3 -m py_compile ts-relay/ts-sni-relay.py`
- **Expected result:** Exit 0 with no syntax errors across all shell and Python scripts
- **Actual result:** Exit 0; all 13 `*.sh` scripts (`proton/`, `usque/`, `ts-relay/`) verified `set -euo pipefail` and `# Sibling Docs:` headers (`missing_set_e=0`, `missing_docs=0`, zero files printed); `py_compile` clean; negative `set -euo pipefail` subshell tests passed (`mock_tailscale_ok: 5 lines printed, no fallback` and `status_sh_no_unguarded_head_ok`, exit 0).
- **Exit code:** 0
- **Stack-gate skip record:** root `/home/mohammad/vpn`; marker scan `proton/*.sh, usque/*.sh, ts-relay/*.sh, ts-relay/ts-sni-relay.py, ts-relay/clients/*.yaml, ts-relay/server/config.json`; matched skills `none`; reason `shell/WireGuard/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + py_compile used`.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Removing or refactoring root/service scripts could break live systemd paths if `/etc/usque/` or `/etc/systemd/system/` expects a specific filename.
- **Rollback plan:** All changes are git-tracked; restore removed files or revert edits via git before running any root install script.

---

## Execution Log & Reasoning

Audit completed in read-only mode before any edits:
- `usque` v4.2.1 (`Diniboy1123/usque`) matches `staging/checksums.txt` and `nativetun --on-connect/--on-disconnect/--always-reconnect` docs.
- Mihomo (`wiki.metacubex.one`) `type: tailscale`, `ts://tailscale` DNS, `hysteria2`, and `dns` keys match `ts-relay/clients/*.yaml`.
- Xray-core (`xtls.github.io`) `hysteria` v2 inbound + `streamSettings.method: "hysteria"` matches `ts-relay/server/config.json`.

Changes executed after Manager approval:
- Removed `usque/finish-root.sh`, `usque/run-as-root.sh`, and `usque/smoke-root.sh` after merging forwarding, DNS, SSH, and service unit checks into `usque/probe-split.sh`.
- Enforced `set -euo pipefail` on `proton/status.sh` (with `grep -c ... || true` guard) and `usque/probe-split.sh`.
- Fixed `usque/usque-up.sh` default gateway/interface parsing to match `^default via ` instead of `^default`, preventing misparse on tunnel reconnects.
- Updated `usque/usque-ssh-link.service` to invoke `/etc/usque/ssh-link.sh` and updated `usque/install-root.sh` to install and enable `ssh-link.sh` + `usque-ssh-link.service`.
- Removed duplicate `/usr/local/bin/ts-relay-net.sh` call in `ts-relay/install.sh` and removed stale Spotify references in `usque/` docs/comments.
- Kept `192.200.0.*` exclusions in `ts-relay/clients/mihomo-tailscale.yaml` because `ts-relay/SETUP.md` documents `192.200.0.0/24` as the Tailscale controlplane fallback range.
- Updated `usque/README.md`, `usque/DECISIONS.md` (ADR-004), and `CHANGELOG.md`.

QA hotfixes applied:
- Guarded `wg show`, `ip route show/get`, `curl`, and `sed` pipelines in `proton/status.sh` against non-zero exits and `pipefail` SIGPIPE from `head`/`sed`.
- Guarded `ip route`, `grep`, and `tailscale status` pipelines in `usque/probe-split.sh` against `pipefail` SIGPIPE, and marked `FAIL=1` when any unit in the service loop is not `active` and `enabled`.
- Changed `usque/install-root.sh` to `systemctl enable usque-ssh-link.service` followed by `systemctl restart usque-ssh-link.service` so re-runs always re-apply `/etc/usque/ssh-link.sh`.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `957fb8faecafd2868a33684a064f4f5507938fa5`
<!-- END_GIT_DIFF -->
