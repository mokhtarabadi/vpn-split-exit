# Task 17: Enhance ts-relay client installation

**File:** `tasks/completed/17-enhance-ts-relay-client-install.md`
**Source:** manager
**Type:** feature
**Status:** closed
**Finished:** 2026-12-28T14:05:21Z
**Submitted:** 2026-12-28T13:50:52Z
**Estimate:** 3h
**Deadline:** 2026-12-28
**Started:** 2026-12-28T13:46:53Z

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `ts-relay/clients/install-client-service.sh`
- `ts-relay/clients/mihomo-tailscale.yaml`
- `ts-relay/clients/mihomo-tailscale.service`
- `ts-relay/README.md`
- `ts-relay/DECISIONS.md`
- `ts-relay/SETUP.md`
- `.gitignore`

## Goal

Make the Tailscale Mihomo client installer fill the auth key from a gitignored `key.txt`, clean up the install flow, and support systemd Linux, MX Linux sysVinit (`service`), and rooted Android with a home shortcut when possible. Also patch the confirmed cognitive-governance gaps in `AGENTS.md`, `docs/conventions.md`, and `.gitignore`.

## Manager's Notes

- Original request: enhance ts-relay client installation. First check for a gitignore file `key.txt` and use it as the key and autofill it. Clean up installation. Support MX Linux that does not have systemd and uses `service`. Support rooted Android, if possible with a shortcut at home, full root Android. Search if needed. Create task, implement, smoke test, then make it ready for Brain.
- Assumption A1: `key.txt` lives at `ts-relay/clients/key.txt` beside the installer, with optional `KEY_FILE` override.
- Assumption A2: cleanup means one-shot install, no manual `sudoedit` of the placeholder, no key printed in logs, and keep an already-real installed key unless `key.txt` is present and the installed config still has the placeholder.
- Assumption A3: MX Linux sysVinit uses `/etc/init.d` plus the `service` command. MX systemd editions keep the existing systemd unit.
- Assumption A4: rooted Android means `su`/uid 0, Magisk-style `/data/adb` persistence, boot via `/data/adb/service.d`, and a control shortcut on shared storage or the invoking user's home.
- Assumption A5: Hands smoke tests stay non-root and use a temp prefix. Live root apply on MX or a phone is a Manager step.
- ZAC applies: no `git add`, `git commit`, `git checkout`, or `git push`.
- Follow-up Manager choice: patch missing governance rules and record that audit work in this current task. Approved plan: move this task back to in-progress, patch F1-F10, then return to QA. No product-code change for the governance patch.

## Local TODOs

- [x] Gitignore `key.txt` and add `key.txt.example`
- [x] Autofill `auth-key` from `key.txt` without printing the secret
- [x] Clean the installer into a one-shot flow with platform detection
- [x] Keep systemd support and add MX sysVinit `service` support
- [x] Add rooted Android install, boot hook, and home shortcut when possible
- [x] Sync slice docs and CHANGELOG
- [x] Run smoke tests and record evidence
- [x] Patch confirmed governance gaps in `AGENTS.md`, `docs/conventions.md`, and `.gitignore`
- [x] Re-run smoke tests, lint, and return this task to QA
- [x] Apply the QA hotfix for Android shells, quoted wrappers, directory modes, stop wait, and commented auth-key lines
- [x] Expand smoke coverage and return the hotfix to QA

## Acceptance Criteria

- [x] `ts-relay/clients/key.txt` is gitignored, and the installer reads that file (or `KEY_FILE`) and writes the key into the installed config
- [x] Installer output never prints the real auth key
- [x] Missing `key.txt` with a remaining placeholder still fails closed
- [x] An existing installed config with a real key is kept unless it still holds the placeholder
- [x] systemd hosts still install `mihomo-tailscale.service`
- [x] sysVinit hosts install an `/etc/init.d/mihomo-tailscale` script usable through `service`
- [x] Rooted Android installs under a persistent root path, can register a Magisk `service.d` boot hook, and writes a home/shared-storage shortcut when that path is writable
- [x] Slice docs and CHANGELOG describe the new installer contract
- [x] Smoke tests cover key autofill, placeholder rejection, gitignore, and platform file emission without requiring live root apply
- [x] `AGENTS.md` requires MCP context/tree reports, the `2>/dev/null` ban, ledger snapshot/`$ifNull`, task-number discipline, `prompt-refactor` for informal input, and a manual-mode context-report handoff
- [x] `docs/conventions.md` names the live renderer and installer, and lists `/etc/mihomo/config.yaml` as a sidecar
- [x] `.gitignore` keeps goal runtime state ignored and does not ignore deliberate `.opencode/cognitive-mode.json`

## Verification Evidence

- **Test command:** rtk test --shell bash 'bash ts-relay/clients/test-install-client.sh'
- **Expected result:** smoke markers for gitignore, key autofill, placeholder fail-closed, systemd/sysv/android artifacts, and no secret leak; exit code 0
- **Actual result:** Fresh hotfix verification on 2026-12-28T14:01:10Z. `sh -n` on the init, Android hook, and control helper exited 0. `bash -n` on the installer and smoke test exited 0. RTK wrapped smoke exited 0. Visible tail: `OK  installer output hides the smoke auth key`, `OK  dummy android start and status succeed`, `OK  dummy android restart replaces the pid`, `OK  dummy android stop leaves status non-zero`, `CLIENT_INSTALL_SMOKE_OK`. `git check-ignore -v ts-relay/clients/key.txt` printed `.gitignore:4:key.txt`. Earlier governance evidence still holds: cognitive-mode.json is not ignored, and the governance file patches were not modified by this hotfix.
- **Exit code:** 0
- **Strict Tooling Gate skip:** repo root `/home/mohammad/vpn-split-exit`; marker scan `build.gradle.kts`, `pyproject.toml`, `package.json`+`next.config.*`, `package.json`+`src/ports/`, `package.json`+`apps/expo`, `vite.config.*`, `nuxt.config.*`, `nest-cli.json`/`prisma/schema.prisma`; matched skills none; reason: shell/WireGuard/systemd/Mihomo only, no app-stack skill. Closest discipline is DSP in `docs/conventions.md`. `android-kotlin` skipped because this change is Magisk/shell install, not Compose/Kotlin. Gate used: `bash -n`, markdown lint, `rtk test --shell bash`.
- **Hands scope:** non-root smoke with `CLIENT_ROOT` temp prefix only. Live root apply on MX Linux or a rooted phone remains a Manager step.

> Verification runner rule: `[exact command]` is the complete underlying test command. The first verification run MUST use the `rtk test` prefix; record the exact prefixed command above. A raw rerun is allowed only after a failed RTK run for detailed diagnostics.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

> **Box-checking mandate:** During the implementation `<summary_phase>`, the Hands MUST check every `## Acceptance Criteria` and `## Definition of Done` box that is genuinely satisfied by the recorded `## Verification Evidence` — do NOT defer box-checking to a closure task. See `<hands_protocols>` for the authoritative instruction.

## Risk & Rollback

- **Risk:** A real Tailscale auth key could leak into git or installer logs. A TUN client started on the exit-node host would fight `mihomo.service`. Android without root cannot create a TUN.
- **Rollback plan:** Revert the installer, unit/init scripts, gitignore, and docs. Existing `/etc/mihomo-client` or `/data/adb/mihomo-client` state can stay until the Manager deletes it.

---

## Execution Log & Reasoning

- 2026-12-28T13:50:30Z: Implemented the one-shot client installer. `ts-relay/clients/key.txt` is gitignored. The installer reads the first non-comment line from `key.txt` or `KEY_FILE`, validates `tskey-auth-*`, rejects the placeholder, and never prints the key.
- Autofill writes the repo YAML into the platform config path. An installed config with a real key is kept. Missing key plus remaining placeholder fails closed.
- Platform detection: `INIT_SYSTEM=systemd|sysv|android|auto`. systemd keeps `mihomo-tailscale.service`. sysVinit installs `/etc/init.d/mihomo-tailscale` and documents `service mihomo-tailscale`. Rooted Android uses `/data/adb/mihomo-client`, Magisk `service.d`, and `/sdcard` or home shortcut.
- Closeout fix: installed `control.sh` is now a wrapper that bakes `CLIENT_PLATFORM` and client paths, then execs `mihomo-client-control.sh`. The Android boot hook and `su -c '.../control.sh start'` no longer fall through to systemd defaults.
- Android installer still requires `bash` because the installer uses bash features. Unrooted Android still uses the Mihomo app. Exit-node host remains forbidden.
- Assumption A1–A5 from Manager's Notes held. Live MX/phone apply was not run; smoke stayed non-root under a temp prefix.
- CHANGELOG Unreleased Added/Changed each appear once. ADR-008 records the installer contract.
- 2026-12-28T13:53:13Z: Manager approved patching governance gaps in this current task. Moved the task from `tasks/qa/` back to `tasks/in-progress/` before edits. Patched `AGENTS.md` for MCP reports, `2>/dev/null`, ledger wording, task-number discipline, `prompt-refactor`, and manual-mode report handoff. Patched `docs/conventions.md` to name `mihomo/render-mihomo-config.sh`, `mihomo/install-service.sh`, and `/etc/mihomo/config.yaml`. Removed the blanket `.opencode/` gitignore so `cognitive-mode.json` stays visible. Product installer code was not changed for this audit. DESIGN.md, docs/architecture.md, and docs/data_model.md remain absent and skipped.
- 2026-12-28T14:01:10Z: Relay QA rejected the client installer. Moved the task back to in-progress and applied only the scoped hotfix. Governance files were left unchanged.
- V1/V2: Android wrappers now start with `#!/system/bin/sh` and dispatch the helper through `/system/bin/sh` or `/bin/sh`. Baked paths are single-quoted. Existing client and home directories are no longer chmodded to 0755. Linux always installs `control.sh`.
- V3: `/sdcard` must be writable before it is used as a shortcut. Shared-storage shortcuts tolerate a failed chmod and document `sh` invocation.
- V4: POSIX scripts enable `pipefail` only when the shell supports it. Invalid control actions exit 2 on every platform. Android stop waits for the old PID before restart. Init stop ignores a kill race. Background starts detach stdin.
- V5: Only an uncommented `auth-key:` line is read or replaced, and the original indentation is kept.
- V6: Smoke now covers syntax, modes, placeholder replacement, comment keys, negative keys, `INIT_SYSTEM=bogus`, invalid actions, paths with spaces, read-only `/sdcard`, and a dummy Android lifecycle. Live MX or phone apply remains a Manager step.
- Assumption: guarded `pipefail` and `kill -0` probes use `2>/dev/null` because failure is the signal, which conventions allow for probes.
- 2026-12-28T14:02:22Z: Relay QA re-audit returned VERDICT: QA_PASSED. V1-V6 were verified against the staged diff and the expanded smoke suite. Next step is Code Reviewer.
- 2026-12-28T14:03:20Z: Code Reviewer returned PO_REVIEW_PENDING. Technical verdict APPROVED with two non-blocking hint nits. Closure waits for Manager approval in Brain ACP Chat.
- 2026-12-28T14:02:22Z: QA Engineer returned VERDICT: QA_PASSED.
- 2026-12-28T14:03:00Z: Code Reviewer returned PO_REVIEW_PENDING (APPROVED technically; 2 non-blocking nits).
- 2026-12-28T14:03:25Z: Manager replied "Approved for closure" in Brain ACP Chat.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `f6bbdc0078ec4ed6ccf6dd22c4013590f56f919d`
<!-- END_GIT_DIFF -->
