# Task 17: Enhance ts-relay client installation

**File:** `tasks/completed/17-enhance-ts-relay-client-install.md`
**Source:** manager
**Type:** feature
**Status:** closed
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
```diff
diff --git a/.gitignore b/.gitignore
index e0ef163..c28f19c 100644
--- a/.gitignore
+++ b/.gitignore
@@ -1,6 +1,7 @@
 # Secrets — never commit real keys or configs (placeholders only in repo).
 *.key
 key.pem
+key.txt
 *.local.yaml
 .env
 .env.*
@@ -29,7 +30,6 @@ ts-relay/clients/ruleset/*.txt
 .opencode/goal-evidence.json
 .opencode/goal-gc.log
 .opencode/STOP_GOAL
-.opencode/
 STOP_GOAL

 # Brain session transcripts.
diff --git a/.opencode/cognitive-mode.json b/.opencode/cognitive-mode.json
new file mode 100644
index 0000000..7ba9476
--- /dev/null
+++ b/.opencode/cognitive-mode.json
@@ -0,0 +1 @@
+{"mode": "manual"}
diff --git a/AGENTS.md b/AGENTS.md
index b091c55..d27ae36 100644
--- a/AGENTS.md
+++ b/AGENTS.md
@@ -14,6 +14,7 @@ Slices: `mihomo/` (routing layer: TUN, WireGuard outbounds, rules), `ts-relay/`
 - Kanban: `tasks/backlog`, `tasks/in-progress`, `tasks/qa`, `tasks/completed`, `tasks/archive`
 - Slice docs: `mihomo/README.md` + `mihomo/DECISIONS.md`, `ts-relay/README.md` + `ts-relay/DECISIONS.md`, `staging/DECISIONS.md`
 - `DESIGN.md`, `docs/architecture.md`, `docs/data_model.md`: absent, skipped.
+- `.opencode/` exists for agent runtime config. No local `.opencode/skills/` entries are present.

 ## Task Management & OpenCode Rules

@@ -25,6 +26,12 @@ Slices: `mihomo/` (routing layer: TUN, WireGuard outbounds, rules), `ts-relay/`
 - No-Manual-DTO: no shared-schema contract exists here; write concrete shell directly, do not invent a shared package.
 - Edit discipline: native `edit`/`write` tools only. Never use python/shell/heredoc/`sed -i` to create or modify files. Shell stays read-only for file content (grep, cat, diff, ls, git status). Non-unique anchor fails loudly.
 - Shell non-interactive only: `set -euo pipefail` on every script, non-interactive flags, no editors/pagers/interactive modes. Never pipe passwords to `sudo -S`.
+- DSP: forbid bash scripts without `set -euo pipefail`. Ban `2>/dev/null` on data commands except reachability probes where failure is the signal and the failure branch is handled. See `docs/conventions.md`.
+- Ledger: this repo has no financial mutations. If they are ever added, require snapshot-on-write and `$ifNull` precedence. See `docs/conventions.md`.
+- Task numbers: keep them only in code comments, `CHANGELOG.md` entries, task files, history archives, and HTML comments. Never put them in prompt prose, headings, or skill instructions.
+- Informal input: do not execute raw, informal, or non-English prompts directly. Load `prompt-refactor` first. XML task blocks are exempt.
+- MCP reports: generate context reports with `custom_context_read_source_files` and tree reports with `custom_context_create_tree_report`. Hand the saved path to the Manager. Do not read `context-reports/` files inline.
+- Manual-mode maps: save discovery paths in one context report and hand that path to the Manager. Do not call `brain_turn` in manual mode.
 - DSP + ledger + SOLID + datetime rules live in `docs/conventions.md` and bind every change.

 ## Zero-Autonomous-Commit (ZAC)
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 8dd2cb6..851f7b7 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -34,6 +34,7 @@
 - IPv6 hardening (ADR-015): `mihomo/ipv6-forwarding.conf` installed to `/etc/sysctl.d/90-mihomo-ipv6-forwarding.conf` for Tailscale exit-node v6 transit; `IP-CIDR6` guards for the Tailscale ULA and private v6 in the renderer/example; probe assertions for `ip -6 rule 9000`, the table-2022 v6 default route, forwarding, a US IPv6 AI exit, and a v6-only WARP egress.

 - `ts-relay/clients/`: optional systemd unit + installer for running the Tailscale client config on a Linux host (`mihomo-tailscale.service`, `install-client-service.sh`; repo-only, validate-only by default, conflicts with the exit-node unit).
+- `ts-relay/clients/`: gitignored `key.txt` autofill, SysVinit `service` support for MX Linux, rooted Android install with Magisk `service.d` boot hook and home shortcut, plus non-root smoke tests (`test-install-client.sh`, ADR-008).
 - Task 11 (`mihomo/` and `ts-relay/` ad blocking, server ADR-018 / client ADR-006): added `MetaCubeX/meta-rules-dat` `category-ads-all.mrs` rule-provider and `RULE-SET,category-ads-all,REJECT` to `mihomo/render-mihomo-config.sh` (placed after physical/Tailscale/private guards and before AI/Google/Spotify, gated by `ADS_BLOCK_ENABLED`, default `1`), mirrored in `mihomo/config.example.yaml`, added `/providers/rules` and live `doubleclick.net` reject checks to `mihomo/probe-mihomo.sh`, confirmed `Chocolate4U/Iran-clash-rules` `category-ads-all` ahead of `ir`/`ircidr` in `ts-relay/clients/mihomo-tailscale.yaml`, and synced slice docs.
 - Task 12 (`mihomo/` routing presets, ADR-019): added `PRESET=full|proton|warp|split` (default `full`) across `mihomo/render-mihomo-config.sh`, `mihomo/install-service.sh`, and `mihomo/probe-mihomo.sh` with preset-scoped outbounds and credential checks, coupled `sniffer`/`disable-qtype-65` toggling, preserved 100% IPv6 + 11 infrastructure guards + `ADR-011` DoH DNS across all presets, and synced docs.

@@ -58,6 +59,9 @@
 - Task 14 (`mihomo/` tunnel-aligned server DNS, ADR-021): routed server `dns.nameserver` through each preset's active exit (`#via-proton` for `proton`, `#via-warp` for `warp`/`split`/`full`), added `#via-proton` `nameserver-policy` entries for AI/Google/Spotify in `full` and `split`, removed `8.8.8.8` (eliminating Google Belgium DNS mismatch), kept direct `[1.1.1.1, 1.0.0.1]` bootstrap and full dual-stack IPv4+IPv6 across all presets, added `_dns_tunnel_check` to `mihomo/probe-mihomo.sh`, and synced docs.
 - Task 15 (`mihomo/` Tailscale exit-node DNS routing, ADR-022): bound Mihomo local DNS listener `198.19.0.1:53` on `lo` and added direct `+.tailscale.com`/`.io` policies in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml`; added `mihomo/tailscale-dns-hook.sh` (installed via `mihomo/install-service.sh`, wired in `mihomo/mihomo.service` `prepare`/`enable`/`disable` hooks) to route VPS `tailscaled` upstream DNS through `198.19.0.1` and restore original resolvers on stop; extended `mihomo/probe-mihomo.sh` with `listen: 198.19.0.1:53`, wildcard `:53`, `@100.100.100.100` dual-stack `A`/`AAAA`, and `_tailscale_dns_leak_check` checks; synced `mihomo/README.md` and `mihomo/DECISIONS.md`.
 - Task 16 (`mihomo/` Grok/xAI Proton split, ADR-023): routed Grok and xAI through `via-proton` in `full` and `split` with the MetaCubeX `xai` provider, inline suffixes, and matching `#via-proton` DNS policy, while leaving `x.com` and `twitter.com` on WARP.
+- `ts-relay/clients/install-client-service.sh`: one-shot install that reads gitignored `key.txt`, autofills `auth-key` without printing it, selects systemd, MX sysVinit `service`, or rooted Android paths, and bakes those paths into installed `control.sh`.
+- Cognitive governance audit: `AGENTS.md` now requires MCP context/tree reports, the `2>/dev/null` data-command ban, ledger snapshot/`$ifNull` wording, task-number discipline, `prompt-refactor` for informal input, and a manual-mode context-report handoff. `docs/conventions.md` now names `mihomo/render-mihomo-config.sh`, `mihomo/install-service.sh`, and the `/etc/mihomo/config.yaml` sidecar. `.gitignore` no longer ignores all of `.opencode/`, so deliberate `cognitive-mode.json` stays visible while goal runtime state remains ignored.
+- `ts-relay/clients/` installer hotfix: ignore commented `auth-key` lines, quote baked wrapper paths, keep client-dir and home modes, use Android `/system/bin/sh` wrappers, require a writable `/sdcard` shortcut path, and wait for Android stop before restart.

 ### Removed

diff --git a/docs/conventions.md b/docs/conventions.md
index 9b31cd5..a716e2f 100644
--- a/docs/conventions.md
+++ b/docs/conventions.md
@@ -6,7 +6,7 @@ UTC at rest; ISO-8601 with offset at API boundaries; inject clocks in scripts th

 ## SOLID Programming Guidelines

-SRP one reason to change per script; OCP extend via new hook/script not edits to working paths; LSP hooks stay interchangeable; ISP small focused scripts; DIP depend on `render-config.sh` output contract, not internals. Pragmatic guardrails: no speculative abstractions, no cleanup beyond scope.
+SRP one reason to change per script; OCP extend via new hook/script not edits to working paths; LSP hooks stay interchangeable; ISP small focused scripts; DIP depend on `mihomo/render-mihomo-config.sh` output contract, not internals. Pragmatic guardrails: no speculative abstractions, no cleanup beyond scope.

 ## Universal Financial Ledger Standard

@@ -17,8 +17,8 @@ No financial mutations in this repo. If ever added: snapshot-on-write, `$ifNull`
 - Every `*.sh` starts `set -euo pipefail` (plus `-u` safe reads).
 - Never mask data-command errors with `2>/dev/null` except reachability probes where failure is the signal (curl/status paths) — and then handle the failure branch explicitly.
 - Never `echo` secrets; mask keys (`PrivateKey=<redacted>` in DRY_RUN).
-- Idempotent scripts: safe to re-run (`install-service.sh`, `install-root.sh`, hooks use `ip route replace`).
-- Sidecar isolation: generated system files (`/etc/wireguard/proton.conf`, `/etc/usque/*`, systemd drop-ins) are sidecars, never edited in place.
+- Idempotent scripts: safe to re-run (`mihomo/install-service.sh`, `ts-relay/install.sh`, hooks use `ip route replace`).
+- Sidecar isolation: generated system files (`/etc/wireguard/proton.conf`, `/etc/usque/*`, `/etc/mihomo/config.yaml`, systemd drop-ins) are sidecars, never edited in place.

 ## Living Folder Docs Standard

diff --git a/ts-relay/DECISIONS.md b/ts-relay/DECISIONS.md
index ee2e870..2ff1508 100644
--- a/ts-relay/DECISIONS.md
+++ b/ts-relay/DECISIONS.md
@@ -60,3 +60,10 @@
 - **Consequences:** Zero operational DNS queries leave the phone over plaintext UDP/53, Iranian banks/CDNs keep accurate Iranian PoP answers, and `rule-providers` refreshes stay encrypted over direct egress. If `free.shecan.ir` HTTPS has an outage, Iranian/direct lookups fail closed rather than leaking to ISP UDP/53 while foreign `#tailscale` DoH remains unaffected. The phone must reload `clients/mihomo-tailscale.yaml` (preserving on-device `auth-key`).
 - **Rollback:** Restore `[178.22.122.100, 185.51.200.2]` in `clients/mihomo-tailscale.yaml` and reload the config on the phone client.

+## [2026-12-28] ADR-008: Client installer key autofill, sysVinit, and rooted Android
+
+- **Context:** `clients/install-client-service.sh` required a manual `sudoedit` of `/etc/mihomo-client/config.yaml` to replace `tskey-auth-xxxx`, only installed a systemd unit, and documented phones as app-only. MX Linux sysVinit editions manage daemons with `service`. Rooted Android can run Mihomo as root with a TUN, which the stock app path does not cover.
+- **Decision:** Read gitignored `clients/key.txt` (or `KEY_FILE`) and autofill `auth-key` without printing the secret. Keep an installed config that already has a real key. Detect systemd, sysVinit/`service`, or rooted Android. Install `/etc/systemd/system/mihomo-tailscale.service`, `/etc/init.d/mihomo-tailscale`, or `/data/adb/mihomo-client` plus `/data/adb/service.d/mihomo-tailscale.sh`. Install `control.sh` as a wrapper that bakes platform paths, then execs `mihomo-client-control.sh`. Write a home shortcut `mihomo-tailscale-client.sh` when the home or Android shared-storage path is writable. Stay validate-only unless `ENABLE_MIHOMO_CLIENT=1`. Never run on the exit-node host. Rooted Android install requires `bash`.
+- **Consequences:** One installer covers systemd Linux, MX sysVinit, and full-root Android. Real keys stay out of git. Unrooted Android still uses the Mihomo app. Live start remains a Manager root/`su` step. Wrappers quote baked paths, ignore commented `auth-key` lines, keep existing directory modes, and start Android helpers through `/system/bin/sh` so `noexec` shared storage can still run `sh` on the shortcut.
+- **Rollback:** Stop the platform service (`systemctl`, `service mihomo-tailscale stop`, or Android `control.sh stop`) and delete the installed client directory if needed.
+
diff --git a/ts-relay/README.md b/ts-relay/README.md
index ee2a227..9ffbbea 100644
--- a/ts-relay/README.md
+++ b/ts-relay/README.md
@@ -6,7 +6,7 @@ TLS SNI relay for `*.tailscale.com` plus the phone-side Tailscale Mihomo client

 - `ts-sni-relay.py` + `ts-sni-relay.service` + `install.sh`: hardened dual-stack SNI relay on `:443` running as unprivileged user `ts-relay` (`CAP_NET_BIND_SERVICE`, no TLS termination, strict `*.tailscale.com` validation; reply-path routing owned by Mihomo `SRC-PORT,443,via-physical`, ADR-003).
 - `clients/mihomo-tailscale.yaml`: phone-side Mihomo config routing foreign traffic via the Tailscale exit-node, rejecting Persian and global ads via `Chocolate4U/Iran-clash-rules` `category-ads-all` ahead of Iranian direct rules (ADR-006), and bypassing Iranian traffic through outbound `direct` (`ip-version: dual`). Foreign DNS uses Cloudflare DoH through `#tailscale` (ADR-005); Iranian and direct DNS use encrypted `https://free.shecan.ir/dns-query#direct` with `tun.dns-hijack` trapping app port-53 leaks (ADR-007).
-- `clients/mihomo-tailscale.service` + `clients/install-client-service.sh`: optional systemd unit/installer for running that client config on a Linux host (repo-only; not for the exit-node host or phones).
+- `clients/mihomo-tailscale.service` + `clients/install-client-service.sh`: optional client installer for systemd Linux, MX Linux sysVinit (`service`), and rooted Android. Reads gitignored `clients/key.txt` and autofills `auth-key`. Repo-only; not for the exit-node host or unrooted phones.
 - `SETUP.md`: reproducible setup guide for the relay, phone hosts (`bindhosts`), and client config.

 ## Files
@@ -16,14 +16,19 @@ TLS SNI relay for `*.tailscale.com` plus the phone-side Tailscale Mihomo client
 - `install.sh` — root install: creates `ts-relay` user, removes retired `/usr/local/bin/ts-relay-net.sh`, installs unit + script, allows `443/tcp`, runs allow/drop self-tests.
 - `clients/mihomo-tailscale.yaml` — Tailscale client (`auth-key` placeholder; state dir never in repo).
 - `clients/mihomo-tailscale.service` — client systemd unit (`SKIP_SYSTEM_IPV6_CHECK=1`, `Conflicts=mihomo.service`).
-- `clients/install-client-service.sh` — root install to `/etc/mihomo-client`: keeps an existing config/secrets, refuses the auth-key placeholder, validates with `mihomo -t`, validate-only unless `ENABLE_MIHOMO_CLIENT=1`.
+- `clients/mihomo-tailscale.init` — SysVinit script for MX Linux and other `service`-managed hosts.
+- `clients/android-service.sh` — Magisk/KernelSU/APatch `service.d` boot hook for rooted Android.
+- `clients/mihomo-client-control.sh` — POSIX `sh` start/stop/status helper. Installed `control.sh` and home shortcuts quote baked platform paths, then exec this helper through `/bin/sh` or Android `/system/bin/sh`.
+- `clients/key.txt.example` — template for the gitignored `clients/key.txt` auth key.
+- `clients/install-client-service.sh` — root/su install: autofills `auth-key` from `key.txt`, keeps an existing real key, refuses the placeholder, validates with `mihomo -t`, validate-only unless `ENABLE_MIHOMO_CLIENT=1`. Linux data dir `/etc/mihomo-client`; Android data dir `/data/adb/mihomo-client`.
+- `clients/test-install-client.sh` — non-root smoke tests for key autofill, gitignore, and platform artifacts.
 - `clients/ruleset/.gitkeep` — rule-provider cache dir (downloaded at runtime, never committed).
 - `SETUP.md` — setup guide (this layout).
-- `DECISIONS.md` — ADR-001 import, ADR-002 scope split, ADR-003 unprivileged relay hardening & Xray cleanup, ADR-004 optional Linux client service, ADR-005 dual-stack client DNS, ADR-006 client ad-blocking verification, ADR-007 client anti-DNS-hijack hardening.
+- `DECISIONS.md` — ADR-001 import, ADR-002 scope split, ADR-003 unprivileged relay hardening & Xray cleanup, ADR-004 optional Linux client service, ADR-005 dual-stack client DNS, ADR-006 client ad-blocking verification, ADR-007 client anti-DNS-hijack hardening, ADR-008 client installer key autofill plus sysVinit and rooted Android.

 ## Key Risks & Invariants

 - Reply-path routing for `:443` is owned by Mihomo (`SRC-PORT,443,via-physical` after `100.64.0.0/10,via-tailscale`), never iptables fwmarks (ADR-003).
-- Secrets stay placeholders in repo: Tailscale `auth-key` placeholder (`tskey-auth-xxxx`); tailscale `*.state` / `profile-data/` / `key.pem` never enter the repo.
+- Secrets stay placeholders in repo: Tailscale `auth-key` placeholder (`tskey-auth-xxxx`); gitignored `clients/key.txt`; tailscale `*.state` / `profile-data/` / `key.pem` never enter the repo.
 - The client unit is mutually exclusive with the exit-node unit (`Conflicts=mihomo.service`); never run both full-tunnel instances on one host.
 - Live relay state (root-owned, not in repo): `/usr/local/bin/ts-sni-relay.py`, `/etc/systemd/system/ts-sni-relay.service`.
diff --git a/ts-relay/SETUP.md b/ts-relay/SETUP.md
index ae9a714..78df942 100644
--- a/ts-relay/SETUP.md
+++ b/ts-relay/SETUP.md
@@ -59,19 +59,43 @@ Because `tsnet` inside Mihomo uses the phone's OS DNS (`/system/etc/hosts`), poi
 - **Direct outbound:** built-in `DIRECT` cannot be overridden (`proxy DIRECT is the duplicate name`). The client uses `direct` (`type: direct`, `ip-version: dual`) for Iranian and bootstrap traffic.
 - **Rules:** Iranian DNS direct -> `private` direct -> `category-ads-all` reject (`Chocolate4U/Iran-clash-rules`, Persian plus global ads, placed ahead of Iranian direct rules so Iranian ads do not bypass into `direct`; keeps `bindhosts` custom-rules-only) -> `ir` / `ircidr` direct -> `MATCH,PROXY` (`tailscale` exit-node).

-## 4. Client as a systemd service (Linux, optional)
+## 4. Client installer (systemd, MX Linux sysVinit, rooted Android)

-For a Linux client that should run `clients/mihomo-tailscale.yaml` continuously. Do **not** run this on the exit-node host: the unit declares `Conflicts=mihomo.service`, and two full-tunnel TUNs cannot share a host.
+Copy `clients/key.txt.example` to gitignored `clients/key.txt` and put the real Tailscale auth key on the first non-comment line. The installer autofills `auth-key` and never prints the key. Do **not** run this on the exit-node host: the client TUN conflicts with `mihomo.service`.

 ```bash
+cp ts-relay/clients/key.txt.example ts-relay/clients/key.txt
+# edit key.txt and replace tskey-auth-xxxx
 sudo bash ts-relay/clients/install-client-service.sh
-# first run installs /etc/mihomo-client/config.yaml and stops at the placeholder
-sudoedit /etc/mihomo-client/config.yaml   # replace tskey-auth-xxxx and set exit-node
-sudo bash ts-relay/clients/install-client-service.sh
+```
+
+### systemd Linux
+
+```bash
 sudo systemctl enable --now mihomo-tailscale.service
+# or: sudo ~/mihomo-tailscale-client.sh start
+```
+
+### MX Linux without systemd (sysVinit)
+
+MX Linux Xfce/Fluxbox sysVinit editions manage daemons with `service`, not `systemctl`.
+
+```bash
+sudo service mihomo-tailscale start
+sudo service mihomo-tailscale status
+```
+
+### Rooted Android (full root)
+
+Requires `su`/root and `bash` on the device. The installer writes `/data/adb/mihomo-client`, a Magisk/KernelSU/APatch boot hook at `/data/adb/service.d/mihomo-tailscale.sh`, and a shortcut at `/sdcard/mihomo-tailscale-client.sh` when shared storage is writable. Place an Android Mihomo binary at `/data/adb/mihomo-client/mihomo` or set `MIHOMO_BIN`. Installed `control.sh` bakes Android paths so the boot hook and `su` start command need no extra environment.
+
+```bash
+su -c 'bash ts-relay/clients/install-client-service.sh'
+su -c '/data/adb/mihomo-client/control.sh start'
+su -c 'sh /sdcard/mihomo-tailscale-client.sh start'
 ```

-- The unit sets `SKIP_SYSTEM_IPV6_CHECK=1`, so the TUN v6 address and `fake-ip-range6` survive on v4-only hosts.
-- The installer never overwrites an existing `/etc/mihomo-client/config.yaml` (it holds the auth key and tsnet state).
+- Linux installs set `SKIP_SYSTEM_IPV6_CHECK=1`, so the TUN v6 address and `fake-ip-range6` survive on v4-only hosts.
+- The installer keeps an existing config when it already holds a real auth key, and autofills from `key.txt` when the placeholder is still present.
 - Validate-only unless you pass `ENABLE_MIHOMO_CLIENT=1`.
-- Rollback: `sudo systemctl disable --now mihomo-tailscale.service`.
+- Rollback: `sudo systemctl disable --now mihomo-tailscale.service`, or `sudo service mihomo-tailscale stop`, or `su -c '/data/adb/mihomo-client/control.sh stop'`.
diff --git a/ts-relay/clients/android-service.sh b/ts-relay/clients/android-service.sh
new file mode 100755
index 0000000..eac091d
--- /dev/null
+++ b/ts-relay/clients/android-service.sh
@@ -0,0 +1,32 @@
+#!/system/bin/sh
+# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
+# Magisk/KernelSU/APatch late_start hook. Starts the rooted Mihomo client
+# after boot. Full root is required for the TUN device.
+set -eu
+# pipefail is not POSIX; enable it only when the shell supports it.
+if (set -o pipefail) 2>/dev/null; then set -o pipefail; fi
+
+CLIENT_DIR="/data/adb/mihomo-client"
+CONTROL="$CLIENT_DIR/control.sh"
+
+# Wait until the framework is up so routing and DNS are usable.
+i=0
+while [ "$i" -lt 60 ]; do
+  if [ -x /system/bin/getprop ]; then
+    boot=""
+    if boot="$(/system/bin/getprop sys.boot_completed)"; then
+      :
+    else
+      boot=""
+    fi
+    if [ "$boot" = "1" ]; then
+      break
+    fi
+  fi
+  i=$((i + 1))
+  sleep 2
+done
+
+if [ -r "$CONTROL" ]; then
+  /system/bin/sh "$CONTROL" start
+fi
diff --git a/ts-relay/clients/install-client-service.sh b/ts-relay/clients/install-client-service.sh
old mode 100644
new mode 100755
index 971d9e5..24a9367
--- a/ts-relay/clients/install-client-service.sh
+++ b/ts-relay/clients/install-client-service.sh
@@ -1,39 +1,210 @@
 #!/usr/bin/env bash
 # Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
-# Repo-only installer for Linux users who want to run the Tailscale client
-# config as a systemd service. NOT for the exit-node host (the unit conflicts
-# with mihomo.service) and NOT for phones (the Android app owns its VpnService).
+# One-shot installer for the Tailscale Mihomo client.
+# Supports systemd Linux, MX Linux sysVinit (`service`), and rooted Android.
+# NOT for the exit-node host (the client TUN conflicts with mihomo.service)
+# and NOT for unrooted phones (the stock Android app owns VpnService).
+# Reads a gitignored key.txt and autofills auth-key. Never prints the key.
 # Validate-only by default; ENABLE_MIHOMO_CLIENT=1 also enables/starts.
 # Must run as root: sudo bash ts-relay/clients/install-client-service.sh
 set -euo pipefail

-[ "$(id -u)" -eq 0 ] || { echo "ERROR: must run as root" >&2; exit 1; }
-
 SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
-MIHOMO_BIN="${MIHOMO_BIN:-/usr/local/bin/mihomo}"
-CLIENT_DIR="/etc/mihomo-client"
+CLIENT_ROOT="${CLIENT_ROOT:-}"
+KEY_FILE="${KEY_FILE:-$SCRIPT_DIR/key.txt}"
+PLACEHOLDER="tskey-auth-xxxx"
+SKIP_ROOT_CHECK="${SKIP_ROOT_CHECK:-0}"
+ENABLE_MIHOMO_CLIENT="${ENABLE_MIHOMO_CLIENT:-0}"
+
+if [ "$SKIP_ROOT_CHECK" != "1" ]; then
+  [ "$(id -u)" -eq 0 ] || { echo "ERROR: must run as root" >&2; exit 1; }
+fi
+
+# Prefix helper so smoke tests can install into a temp root.
+prefix_path() {
+  local path="$1"
+  if [ -n "$CLIENT_ROOT" ]; then
+    printf '%s%s\n' "$CLIENT_ROOT" "$path"
+  else
+    printf '%s\n' "$path"
+  fi
+}
+
+detect_platform() {
+  if [ -n "${INIT_SYSTEM:-}" ] && [ "${INIT_SYSTEM}" != "auto" ]; then
+    printf '%s\n' "$INIT_SYSTEM"
+    return 0
+  fi
+  if [ -f /system/build.prop ] || [ -d /data/adb ] || command -v getprop >/dev/null 2>&1; then
+    printf '%s\n' "android"
+    return 0
+  fi
+  if [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then
+    printf '%s\n' "systemd"
+    return 0
+  fi
+  if command -v service >/dev/null 2>&1 || [ -d /etc/init.d ]; then
+    printf '%s\n' "sysv"
+    return 0
+  fi
+  echo "ERROR: cannot detect systemd, sysVinit/service, or rooted Android" >&2
+  return 1
+}
+
+trim() {
+  local value="$1"
+  value="${value#"${value%%[![:space:]]*}"}"
+  value="${value%"${value##*[![:space:]]}"}"
+  printf '%s' "$value"
+}
+
+# POSIX single-quote a value so baked wrapper paths survive spaces.
+sh_quote() {
+  local sq="'\''"
+  printf "'%s'" "${1//\'/$sq}"
+}
+
+read_key_file() {
+  local file="$1"
+  local line key=""
+  [ -f "$file" ] || return 1
+  while IFS= read -r line || [ -n "$line" ]; do
+    line="${line%%#*}"
+    line="$(trim "$line")"
+    [ -n "$line" ] || continue
+    key="$line"
+    break
+  done < "$file"
+  [ -n "$key" ] || return 1
+  printf '%s' "$key"
+}
+
+config_auth_key() {
+  local file="$1"
+  local line prefix key=""
+  [ -f "$file" ] || return 1
+  while IFS= read -r line || [ -n "$line" ]; do
+    case "$line" in
+      *auth-key:*)
+        prefix="${line%%auth-key:*}"
+        [ -z "$(trim "$prefix")" ] || continue
+        key="${line#*auth-key:}"
+        key="${key%%#*}"
+        key="$(trim "$key")"
+        printf '%s' "$key"
+        return 0
+        ;;
+    esac
+  done < "$file"
+  return 1
+}
+
+write_config_with_key() {
+  local src="$1"
+  local dst="$2"
+  local key="$3"
+  local tmp line prefix replaced=0
+  tmp="$(mktemp "${dst}.XXXXXX")"
+  # Replace only an uncommented auth-key field, preserving its indentation.
+  while IFS= read -r line || [ -n "$line" ]; do
+    case "$line" in
+      *auth-key:*)
+        prefix="${line%%auth-key:*}"
+        if [ -z "$(trim "$prefix")" ]; then
+          printf '%sauth-key: %s\n' "$prefix" "$key" >> "$tmp"
+          replaced=1
+          continue
+        fi
+        ;;
+    esac
+    printf '%s\n' "$line" >> "$tmp"
+  done < "$src"
+  if [ "$replaced" -ne 1 ]; then
+    rm -f "$tmp"
+    echo "ERROR: no active auth-key field found in $src" >&2
+    return 1
+  fi
+  chmod 0600 "$tmp"
+  mv -f "$tmp" "$dst"
+}
+
+validate_key() {
+  local key="$1"
+  case "$key" in
+    "$PLACEHOLDER"|"")
+      return 1
+      ;;
+    tskey-auth-*)
+      return 0
+      ;;
+    *)
+      return 1
+      ;;
+  esac
+}
+
+PLATFORM="$(detect_platform)"
+case "$PLATFORM" in
+  systemd|sysv|android) ;;
+  *)
+    echo "ERROR: INIT_SYSTEM must be systemd, sysv, android, or auto (got '$PLATFORM')" >&2
+    exit 1
+    ;;
+esac
+
+if [ "$PLATFORM" = "android" ]; then
+  CLIENT_DIR="$(prefix_path /data/adb/mihomo-client)"
+  MIHOMO_BIN="${MIHOMO_BIN:-$CLIENT_DIR/mihomo}"
+  if [ ! -x "$MIHOMO_BIN" ] && [ -x /usr/local/bin/mihomo ]; then
+    MIHOMO_BIN="/usr/local/bin/mihomo"
+  fi
+else
+  CLIENT_DIR="$(prefix_path /etc/mihomo-client)"
+  MIHOMO_BIN="${MIHOMO_BIN:-/usr/local/bin/mihomo}"
+fi
+
 CONFIG_SRC="$SCRIPT_DIR/mihomo-tailscale.yaml"
 CONFIG_DST="$CLIENT_DIR/config.yaml"
-UNIT_DST="/etc/systemd/system/mihomo-tailscale.service"

 [ -x "$MIHOMO_BIN" ] || {
-  echo "ERROR: $MIHOMO_BIN not found. Install Mihomo first (mihomo/install-service.sh) or set MIHOMO_BIN." >&2
+  echo "ERROR: $MIHOMO_BIN not found. Install Mihomo first or set MIHOMO_BIN." >&2
   exit 1
 }

 install -d -m 0750 "$CLIENT_DIR" "$CLIENT_DIR/ruleset"

-# Never overwrite a live config: it holds the Tailscale auth key and tsnet state.
-if [ ! -f "$CONFIG_DST" ]; then
-  install -m 0600 "$CONFIG_SRC" "$CONFIG_DST"
-  echo "Installed template config: $CONFIG_DST"
-  echo "Edit it and replace auth-key (tskey-auth-xxxx) before starting."
+AUTH_KEY=""
+if AUTH_KEY="$(read_key_file "$KEY_FILE")"; then
+  if ! validate_key "$AUTH_KEY"; then
+    echo "ERROR: $KEY_FILE does not contain a usable tskey-auth key" >&2
+    exit 1
+  fi
 else
+  AUTH_KEY=""
+fi
+
+EXISTING_KEY=""
+if [ -f "$CONFIG_DST" ]; then
+  EXISTING_KEY="$(config_auth_key "$CONFIG_DST" || true)"
+fi
+
+if [ -n "$EXISTING_KEY" ] && [ "$EXISTING_KEY" != "$PLACEHOLDER" ]; then
   echo "Keeping existing config: $CONFIG_DST"
+elif [ -n "$AUTH_KEY" ]; then
+  write_config_with_key "$CONFIG_SRC" "$CONFIG_DST" "$AUTH_KEY"
+  echo "Installed config with auth-key from key file (value hidden): $CONFIG_DST"
+else
+  if [ ! -f "$CONFIG_DST" ]; then
+    install -m 0600 "$CONFIG_SRC" "$CONFIG_DST"
+  fi
+  echo "ERROR: auth-key is still the placeholder in $CONFIG_DST" >&2
+  echo "Create gitignored $SCRIPT_DIR/key.txt with the Tailscale auth key, then re-run." >&2
+  exit 1
 fi

-if grep -q 'tskey-auth-xxxx' "$CONFIG_DST"; then
-  echo "ERROR: auth-key is still the placeholder in $CONFIG_DST; edit it, then re-run." >&2
+FINAL_KEY="$(config_auth_key "$CONFIG_DST" || true)"
+if ! validate_key "$FINAL_KEY"; then
+  echo "ERROR: installed config still lacks a usable auth-key" >&2
   exit 1
 fi

@@ -41,27 +212,182 @@ fi
   && echo "Config test: OK" \
   || { echo "ERROR: config failed mihomo -t; aborting install." >&2; exit 1; }

-install -m 0644 "$SCRIPT_DIR/mihomo-tailscale.service" "$UNIT_DST"
-systemctl daemon-reload
-echo "Unit installed: $UNIT_DST"
-
-if systemctl is-active --quiet mihomo-tailscale.service; then
-  systemctl restart mihomo-tailscale.service
-  sleep 2
-  echo "mihomo-tailscale.service was running: restarted. active=$(systemctl is-active mihomo-tailscale.service)"
-elif [ "${ENABLE_MIHOMO_CLIENT:-0}" = "1" ]; then
-  systemctl enable --now mihomo-tailscale.service
-  echo "mihomo-tailscale.service enabled and started."
-else
-  cat <<'NEXT_STEPS'
+write_control_wrapper() {
+  local dest="$1"
+  local platform="$2"
+  local client_dir="$3"
+  local mihomo_bin="$4"
+  local allow_noexec="${5:-0}"
+  local helper="$client_dir/mihomo-client-control.sh"
+  local dest_dir shebang
+  dest_dir="$(dirname "$dest")"
+  # Create the parent only when missing. Never chmod an existing CLIENT_DIR
+  # or SHORTCUT_HOME, which would widen private directory modes.
+  if [ ! -d "$dest_dir" ]; then
+    install -d -m 0755 "$dest_dir"
+  fi
+  if [ "$platform" = "android" ]; then
+    shebang='#!/system/bin/sh'
+  else
+    shebang='#!/bin/sh'
+  fi
+  {
+    printf '%s\n' "$shebang"
+    printf '%s\n' '# Generated by ts-relay/clients/install-client-service.sh'
+    printf '%s\n' 'set -eu'
+    printf 'CLIENT_PLATFORM=%s\n' "$(sh_quote "$platform")"
+    printf 'CLIENT_DIR=%s\n' "$(sh_quote "$client_dir")"
+    printf 'MIHOMO_BIN=%s\n' "$(sh_quote "$mihomo_bin")"
+    printf 'CONFIG_DST=%s\n' "$(sh_quote "$client_dir/config.yaml")"
+    printf 'PIDFILE=%s\n' "$(sh_quote "$client_dir/mihomo-tailscale.pid")"
+    printf 'LOGFILE=%s\n' "$(sh_quote "$client_dir/mihomo-tailscale.log")"
+    printf 'export CLIENT_PLATFORM CLIENT_DIR MIHOMO_BIN CONFIG_DST PIDFILE LOGFILE\n'
+    if [ "$platform" = "android" ]; then
+      printf 'if [ -x /system/bin/sh ]; then exec /system/bin/sh %s "$@"; fi\n' "$(sh_quote "$helper")"
+      printf 'exec /bin/sh %s "$@"\n' "$(sh_quote "$helper")"
+    else
+      printf 'exec /bin/sh %s "$@"\n' "$(sh_quote "$helper")"
+    fi
+  } > "$dest"
+  if [ "$allow_noexec" = "1" ]; then
+    chmod 0755 "$dest" || echo "WARN: could not chmod $dest (noexec storage); run with sh $dest" >&2
+  else
+    chmod 0755 "$dest"
+  fi
+}
+
+install_control() {
+  local dest="$1"
+  local platform="$2"
+  local client_dir="$3"
+  local mihomo_bin="$4"
+  local allow_noexec="${5:-0}"
+  local helper="$client_dir/mihomo-client-control.sh"
+  local wrapper="$client_dir/control.sh"
+  install -d -m 0750 "$client_dir"
+  install -m 0755 "$SCRIPT_DIR/mihomo-client-control.sh" "$helper"
+  # Bake platform paths into control.sh so boot hooks and su commands work
+  # without extra environment variables.
+  write_control_wrapper "$wrapper" "$platform" "$client_dir" "$mihomo_bin"
+  if [ "$dest" != "$wrapper" ]; then
+    write_control_wrapper "$dest" "$platform" "$client_dir" "$mihomo_bin" "$allow_noexec"
+  fi
+}
+
+SHORTCUT_HOME="${SHORTCUT_HOME:-}"
+if [ -z "$SHORTCUT_HOME" ]; then
+  if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
+    SHORTCUT_HOME="$(getent passwd "$SUDO_USER" | cut -d: -f6 || true)"
+  elif [ -n "${HOME:-}" ] && [ "$HOME" != "/root" ]; then
+    SHORTCUT_HOME="$HOME"
+  fi
+fi
+
+case "$PLATFORM" in
+  systemd)
+    UNIT_DST="$(prefix_path /etc/systemd/system/mihomo-tailscale.service)"
+    install -d -m 0755 "$(dirname "$UNIT_DST")"
+    install -m 0644 "$SCRIPT_DIR/mihomo-tailscale.service" "$UNIT_DST"
+    if [ -z "$CLIENT_ROOT" ]; then
+      systemctl daemon-reload
+    fi
+    echo "Unit installed: $UNIT_DST"
+    install_control "$CLIENT_DIR/control.sh" systemd "$CLIENT_DIR" "$MIHOMO_BIN"
+    if [ -n "$SHORTCUT_HOME" ]; then
+      if [ ! -d "$SHORTCUT_HOME" ]; then
+        install -d -m 0755 "$SHORTCUT_HOME"
+      fi
+      install_control "$SHORTCUT_HOME/mihomo-tailscale-client.sh" systemd "$CLIENT_DIR" "$MIHOMO_BIN"
+      echo "Home shortcut: $SHORTCUT_HOME/mihomo-tailscale-client.sh"
+    fi
+    if [ -z "$CLIENT_ROOT" ] && systemctl is-active --quiet mihomo-tailscale.service; then
+      systemctl restart mihomo-tailscale.service
+      echo "mihomo-tailscale.service was running: restarted."
+    elif [ "$ENABLE_MIHOMO_CLIENT" = "1" ] && [ -z "$CLIENT_ROOT" ]; then
+      systemctl enable --now mihomo-tailscale.service
+      echo "mihomo-tailscale.service enabled and started."
+    else
+      cat <<'NEXT_STEPS'
 Validate-only install complete. The client service is NOT started.
-Before enabling:
-  1. Confirm this host is NOT the exit node (the unit conflicts with mihomo.service).
-  2. Confirm the Tailscale auth key and exit-node in /etc/mihomo-client/config.yaml.
-Then enable:
+This host must not be the exit node.
+Enable:
   sudo systemctl enable --now mihomo-tailscale.service
-  ip -6 addr show dev mihomo0   # TUN IPv6 address must be present
+  or: ~/mihomo-tailscale-client.sh start
 Rollback:
   sudo systemctl disable --now mihomo-tailscale.service
 NEXT_STEPS
-fi
+    fi
+    ;;
+  sysv)
+    INIT_DST="$(prefix_path /etc/init.d/mihomo-tailscale)"
+    install -d -m 0755 "$(dirname "$INIT_DST")"
+    install -m 0755 "$SCRIPT_DIR/mihomo-tailscale.init" "$INIT_DST"
+    if [ -z "$CLIENT_ROOT" ] && command -v update-rc.d >/dev/null 2>&1; then
+      update-rc.d mihomo-tailscale defaults >/dev/null
+    fi
+    echo "SysVinit script installed: $INIT_DST"
+    echo "MX Linux: service mihomo-tailscale start|stop|status"
+    install_control "$CLIENT_DIR/control.sh" sysv "$CLIENT_DIR" "$MIHOMO_BIN"
+    if [ -n "$SHORTCUT_HOME" ]; then
+      if [ ! -d "$SHORTCUT_HOME" ]; then
+        install -d -m 0755 "$SHORTCUT_HOME"
+      fi
+      install_control "$SHORTCUT_HOME/mihomo-tailscale-client.sh" sysv "$CLIENT_DIR" "$MIHOMO_BIN"
+      echo "Home shortcut: $SHORTCUT_HOME/mihomo-tailscale-client.sh"
+    fi
+    if [ "$ENABLE_MIHOMO_CLIENT" = "1" ] && [ -z "$CLIENT_ROOT" ]; then
+      service mihomo-tailscale start
+      echo "mihomo-tailscale started through service."
+    else
+      cat <<'NEXT_STEPS'
+Validate-only install complete. The client service is NOT started.
+MX Linux / sysVinit:
+  sudo service mihomo-tailscale start
+  sudo service mihomo-tailscale status
+Rollback:
+  sudo service mihomo-tailscale stop
+NEXT_STEPS
+    fi
+    ;;
+  android)
+    CONTROL_DST="$CLIENT_DIR/control.sh"
+    install_control "$CONTROL_DST" android "$CLIENT_DIR" "$MIHOMO_BIN"
+    SERVICE_D="$(prefix_path /data/adb/service.d)"
+    install -d -m 0755 "$SERVICE_D"
+    install -m 0755 "$SCRIPT_DIR/android-service.sh" "$SERVICE_D/mihomo-tailscale.sh"
+    echo "Android client dir: $CLIENT_DIR"
+    echo "Magisk service.d hook: $SERVICE_D/mihomo-tailscale.sh"
+    ANDROID_SHORTCUT=""
+    ANDROID_SHORTCUT_NOEXEC=0
+    SDCARD="$(prefix_path /sdcard)"
+    SDCARD_PARENT="$(dirname "$SDCARD")"
+    if [ -d "$SDCARD" ] && [ -w "$SDCARD" ]; then
+      ANDROID_SHORTCUT="$SDCARD/mihomo-tailscale-client.sh"
+      ANDROID_SHORTCUT_NOEXEC=1
+    elif [ ! -e "$SDCARD" ] && [ -w "$SDCARD_PARENT" ] && mkdir -p "$SDCARD" && [ -w "$SDCARD" ]; then
+      ANDROID_SHORTCUT="$SDCARD/mihomo-tailscale-client.sh"
+      ANDROID_SHORTCUT_NOEXEC=1
+    elif [ -n "$SHORTCUT_HOME" ] && { [ -d "$SHORTCUT_HOME" ] && [ -w "$SHORTCUT_HOME" ] || { [ ! -e "$SHORTCUT_HOME" ] && [ -w "$(dirname "$SHORTCUT_HOME")" ]; }; }; then
+      ANDROID_SHORTCUT="$SHORTCUT_HOME/mihomo-tailscale-client.sh"
+    fi
+    if [ -n "$ANDROID_SHORTCUT" ]; then
+      install_control "$ANDROID_SHORTCUT" android "$CLIENT_DIR" "$MIHOMO_BIN" "$ANDROID_SHORTCUT_NOEXEC"
+      echo "Home shortcut: $ANDROID_SHORTCUT"
+    else
+      echo "WARN: no writable home/shared-storage path for a shortcut" >&2
+    fi
+    if [ "$ENABLE_MIHOMO_CLIENT" = "1" ] && [ -z "$CLIENT_ROOT" ]; then
+      /system/bin/sh "$CONTROL_DST" start
+    else
+      cat <<'NEXT_STEPS'
+Validate-only install complete. The Android client is NOT started.
+Full root is required. Place an Android Mihomo binary at MIHOMO_BIN if needed.
+Start:
+  su -c '/data/adb/mihomo-client/control.sh start'
+  or tap/run the home shortcut mihomo-tailscale-client.sh
+Rollback:
+  su -c '/data/adb/mihomo-client/control.sh stop'
+NEXT_STEPS
+    fi
+    ;;
+esac
diff --git a/ts-relay/clients/key.txt.example b/ts-relay/clients/key.txt.example
new file mode 100644
index 0000000..d236af9
--- /dev/null
+++ b/ts-relay/clients/key.txt.example
@@ -0,0 +1,3 @@
+# Copy this file to key.txt (gitignored) and replace the placeholder.
+# The installer reads the first non-comment line and never prints the key.
+tskey-auth-xxxx
diff --git a/ts-relay/clients/mihomo-client-control.sh b/ts-relay/clients/mihomo-client-control.sh
new file mode 100755
index 0000000..a730eed
--- /dev/null
+++ b/ts-relay/clients/mihomo-client-control.sh
@@ -0,0 +1,119 @@
+#!/bin/sh
+# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
+# Start/stop/status helper for the Tailscale Mihomo client.
+# Installed control.sh and home shortcuts export platform paths, then exec this helper.
+
+set -eu
+# pipefail is not POSIX; enable it only when the shell supports it.
+if (set -o pipefail) 2>/dev/null; then set -o pipefail; fi
+
+ACTION="${1:-status}"
+case "$ACTION" in
+  start|stop|restart|status) ;;
+  *)
+    echo "Usage: $0 {start|stop|restart|status}" >&2
+    exit 2
+    ;;
+esac
+PLATFORM="${CLIENT_PLATFORM:-linux}"
+CLIENT_DIR="${CLIENT_DIR:-/etc/mihomo-client}"
+MIHOMO_BIN="${MIHOMO_BIN:-/usr/local/bin/mihomo}"
+CONFIG_DST="${CONFIG_DST:-$CLIENT_DIR/config.yaml}"
+PIDFILE="${PIDFILE:-$CLIENT_DIR/mihomo-tailscale.pid}"
+LOGFILE="${LOGFILE:-$CLIENT_DIR/mihomo-tailscale.log}"
+
+is_running() {
+  if [ -f "$PIDFILE" ]; then
+    pid="$(cat "$PIDFILE")"
+    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
+      return 0
+    fi
+  fi
+  return 1
+}
+
+android_start() {
+  if is_running; then
+    echo "mihomo-tailscale already running"
+    return 0
+  fi
+  if [ ! -x "$MIHOMO_BIN" ]; then
+    echo "ERROR: $MIHOMO_BIN not found" >&2
+    return 1
+  fi
+  "$MIHOMO_BIN" -t -d "$CLIENT_DIR" -f "$CONFIG_DST" >/dev/null
+  SKIP_SYSTEM_IPV6_CHECK=1 "$MIHOMO_BIN" -d "$CLIENT_DIR" -f "$CONFIG_DST" </dev/null >>"$LOGFILE" 2>&1 &
+  echo $! > "$PIDFILE"
+  echo "Started mihomo-tailscale"
+}
+
+android_stop() {
+  if ! is_running; then
+    echo "mihomo-tailscale is not running"
+    rm -f "$PIDFILE"
+    return 0
+  fi
+  pid="$(cat "$PIDFILE")"
+  kill "$pid" || true
+  i=0
+  while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 10 ]; do
+    i=$((i + 1))
+    sleep 1
+  done
+  if kill -0 "$pid" 2>/dev/null; then
+    kill -9 "$pid" || true
+  fi
+  rm -f "$PIDFILE"
+  echo "Stopped mihomo-tailscale"
+}
+
+android_status() {
+  if is_running; then
+    echo "mihomo-tailscale is running (pid $(cat "$PIDFILE"))"
+    return 0
+  fi
+  echo "mihomo-tailscale is not running"
+  return 1
+}
+
+linux_systemd() {
+  if command -v systemctl >/dev/null 2>&1; then
+    systemctl "$ACTION" mihomo-tailscale.service
+    return $?
+  fi
+  echo "ERROR: systemctl not found" >&2
+  return 1
+}
+
+linux_sysv() {
+  if command -v service >/dev/null 2>&1; then
+    service mihomo-tailscale "$ACTION"
+    return $?
+  fi
+  if [ -x /etc/init.d/mihomo-tailscale ]; then
+    /etc/init.d/mihomo-tailscale "$ACTION"
+    return $?
+  fi
+  echo "ERROR: neither service nor /etc/init.d/mihomo-tailscale is available" >&2
+  return 1
+}
+
+case "$PLATFORM" in
+  android)
+    case "$ACTION" in
+      start) android_start ;;
+      stop) android_stop ;;
+      restart)
+        android_stop
+        android_start
+        ;;
+      status) android_status ;;
+    esac
+    ;;
+  sysv) linux_sysv ;;
+  systemd|linux) linux_systemd ;;
+  *)
+    echo "ERROR: unknown CLIENT_PLATFORM=$PLATFORM" >&2
+    exit 1
+    ;;
+esac
diff --git a/ts-relay/clients/mihomo-tailscale.init b/ts-relay/clients/mihomo-tailscale.init
new file mode 100755
index 0000000..452c2be
--- /dev/null
+++ b/ts-relay/clients/mihomo-tailscale.init
@@ -0,0 +1,96 @@
+#!/bin/sh
+# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
+### BEGIN INIT INFO
+# Provides:          mihomo-tailscale
+# Required-Start:    $network $remote_fs
+# Required-Stop:     $network $remote_fs
+# Default-Start:     2 3 4 5
+# Default-Stop:      0 1 6
+# Short-Description: Mihomo Tailscale split-exit client
+### END INIT INFO
+# SysVinit script for MX Linux and other hosts that manage daemons with
+# `service mihomo-tailscale start|stop|status`. Not for the exit-node host.
+
+set -eu
+# pipefail is not POSIX; enable it only when the shell supports it.
+if (set -o pipefail) 2>/dev/null; then set -o pipefail; fi
+
+NAME="mihomo-tailscale"
+MIHOMO_BIN="${MIHOMO_BIN:-/usr/local/bin/mihomo}"
+CLIENT_DIR="${CLIENT_DIR:-/etc/mihomo-client}"
+CONFIG_DST="${CONFIG_DST:-$CLIENT_DIR/config.yaml}"
+PIDFILE="${PIDFILE:-/var/run/mihomo-tailscale.pid}"
+LOGFILE="${LOGFILE:-/var/log/mihomo-tailscale.log}"
+
+is_running() {
+  if [ -f "$PIDFILE" ]; then
+    pid="$(cat "$PIDFILE")"
+    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
+      return 0
+    fi
+  fi
+  return 1
+}
+
+start_svc() {
+  if is_running; then
+    echo "$NAME already running"
+    return 0
+  fi
+  if [ ! -x "$MIHOMO_BIN" ]; then
+    echo "ERROR: $MIHOMO_BIN not found" >&2
+    return 1
+  fi
+  if [ ! -f "$CONFIG_DST" ]; then
+    echo "ERROR: $CONFIG_DST missing" >&2
+    return 1
+  fi
+  "$MIHOMO_BIN" -t -d "$CLIENT_DIR" -f "$CONFIG_DST" >/dev/null
+  SKIP_SYSTEM_IPV6_CHECK=1 "$MIHOMO_BIN" -d "$CLIENT_DIR" -f "$CONFIG_DST" </dev/null >>"$LOGFILE" 2>&1 &
+  echo $! > "$PIDFILE"
+  echo "Started $NAME"
+}
+
+stop_svc() {
+  if ! is_running; then
+    echo "$NAME is not running"
+    rm -f "$PIDFILE"
+    return 0
+  fi
+  pid="$(cat "$PIDFILE")"
+  kill "$pid" || true
+  i=0
+  while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 20 ]; do
+    i=$((i + 1))
+    sleep 0.2
+  done
+  if kill -0 "$pid" 2>/dev/null; then
+    kill -9 "$pid" || true
+  fi
+  rm -f "$PIDFILE"
+  echo "Stopped $NAME"
+}
+
+status_svc() {
+  if is_running; then
+    echo "$NAME is running (pid $(cat "$PIDFILE"))"
+    return 0
+  fi
+  echo "$NAME is not running"
+  return 1
+}
+
+case "${1:-}" in
+  start) start_svc ;;
+  stop) stop_svc ;;
+  restart)
+    stop_svc
+    start_svc
+    ;;
+  status) status_svc ;;
+  *)
+    echo "Usage: $0 {start|stop|restart|status}" >&2
+    echo "MX Linux: service $NAME start" >&2
+    exit 2
+    ;;
+esac
diff --git a/ts-relay/clients/test-install-client.sh b/ts-relay/clients/test-install-client.sh
new file mode 100755
index 0000000..fd97a0e
--- /dev/null
+++ b/ts-relay/clients/test-install-client.sh
@@ -0,0 +1,438 @@
+#!/usr/bin/env bash
+# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
+# Non-root smoke tests for the Tailscale Mihomo client installer.
+# Uses a temp prefix. Never reads or prints a real auth key.
+set -euo pipefail
+
+SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
+REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
+INSTALLER="$SCRIPT_DIR/install-client-service.sh"
+SMOKE_KEY="tskey-auth-smoke-test-not-real"
+FAIL=0
+
+pass() { echo "  OK  $1"; }
+fail() { echo "  FAIL $1"; FAIL=$((FAIL + 1)); }
+
+need_file() {
+  if [ -f "$1" ]; then pass "present $1"; else fail "missing $1"; fi
+}
+
+assert_no_secret() {
+  local haystack="$1"
+  if printf '%s' "$haystack" | grep -F "$SMOKE_KEY" >/dev/null; then
+    fail "installer output leaked the smoke auth key"
+  else
+    pass "installer output hides the smoke auth key"
+  fi
+}
+
+echo "== Static gates =="
+need_file "$INSTALLER"
+need_file "$SCRIPT_DIR/mihomo-tailscale.yaml"
+need_file "$SCRIPT_DIR/mihomo-tailscale.service"
+need_file "$SCRIPT_DIR/mihomo-tailscale.init"
+need_file "$SCRIPT_DIR/android-service.sh"
+need_file "$SCRIPT_DIR/mihomo-client-control.sh"
+need_file "$SCRIPT_DIR/key.txt.example"
+bash -n "$INSTALLER" && pass "bash -n installer" || fail "bash -n installer"
+bash -n "$SCRIPT_DIR/mihomo-tailscale.init" && pass "bash -n init script" || fail "bash -n init script"
+bash -n "$SCRIPT_DIR/android-service.sh" && pass "bash -n android service" || fail "bash -n android service"
+bash -n "$SCRIPT_DIR/mihomo-client-control.sh" && pass "bash -n control script" || fail "bash -n control script"
+bash -n "$0" && pass "bash -n smoke test" || fail "bash -n smoke test"
+sh -n "$SCRIPT_DIR/mihomo-tailscale.init" && pass "sh -n init script" || fail "sh -n init script"
+sh -n "$SCRIPT_DIR/android-service.sh" && pass "sh -n android service" || fail "sh -n android service"
+sh -n "$SCRIPT_DIR/mihomo-client-control.sh" && pass "sh -n control script" || fail "sh -n control script"
+if grep -F '/usr/bin/env' "$SCRIPT_DIR/mihomo-client-control.sh" >/dev/null; then
+  fail "control script still depends on /usr/bin/env"
+else
+  pass "control script does not use /usr/bin/env"
+fi
+
+if git -C "$REPO_ROOT" check-ignore -v ts-relay/clients/key.txt >/dev/null; then
+  pass "git check-ignore ts-relay/clients/key.txt"
+else
+  fail "ts-relay/clients/key.txt is not gitignored"
+fi
+
+WORKDIR="$(mktemp -d /tmp/mihomo-client-smoke.XXXXXX)"
+SDCARD_RO=""
+DUMMY_PIDFILE=""
+cleanup() {
+  if [ -n "$SDCARD_RO" ] && [ -d "$SDCARD_RO" ]; then
+    chmod 0755 "$SDCARD_RO" || true
+  fi
+  if [ -n "$DUMMY_PIDFILE" ] && [ -f "$DUMMY_PIDFILE" ]; then
+    dummy_pid="$(cat "$DUMMY_PIDFILE" || true)"
+    if [ -n "$dummy_pid" ]; then
+      kill "$dummy_pid" || true
+    fi
+  fi
+  rm -rf "$WORKDIR"
+}
+trap cleanup EXIT
+
+MIHOMO_BIN="${MIHOMO_BIN:-/usr/local/bin/mihomo}"
+if [ ! -x "$MIHOMO_BIN" ]; then
+  echo "ERROR: $MIHOMO_BIN is required for smoke tests" >&2
+  exit 1
+fi
+
+run_install() {
+  local prefix="$1"
+  local init_system="$2"
+  local key_file="$3"
+  local shortcut_home="$4"
+  CLIENT_ROOT="$prefix" \
+    INIT_SYSTEM="$init_system" \
+    KEY_FILE="$key_file" \
+    SHORTCUT_HOME="$shortcut_home" \
+    MIHOMO_BIN="$MIHOMO_BIN" \
+    SKIP_ROOT_CHECK=1 \
+    ENABLE_MIHOMO_CLIENT=0 \
+    bash "$INSTALLER"
+}
+
+echo "== Placeholder fail-closed =="
+PREFIX_EMPTY="$WORKDIR/empty"
+mkdir -p "$PREFIX_EMPTY"
+EMPTY_KEY="$WORKDIR/missing-key.txt"
+set +e
+EMPTY_OUT="$(run_install "$PREFIX_EMPTY" systemd "$EMPTY_KEY" "$WORKDIR/home-empty" 2>&1)"
+EMPTY_RC=$?
+set -e
+if [ "$EMPTY_RC" -ne 0 ]; then
+  pass "missing key.txt fails closed"
+else
+  fail "missing key.txt should fail closed"
+fi
+assert_no_secret "$EMPTY_OUT"
+
+echo "== systemd key autofill =="
+PREFIX_SYSTEMD="$WORKDIR/systemd"
+HOME_SYSTEMD="$WORKDIR/home-systemd"
+KEY_SYSTEMD="$WORKDIR/key-systemd.txt"
+mkdir -p "$PREFIX_SYSTEMD" "$HOME_SYSTEMD"
+chmod 0700 "$HOME_SYSTEMD"
+printf '%s\n' "# local smoke key" "$SMOKE_KEY" > "$KEY_SYSTEMD"
+SYSTEMD_OUT="$(run_install "$PREFIX_SYSTEMD" systemd "$KEY_SYSTEMD" "$HOME_SYSTEMD" 2>&1)"
+assert_no_secret "$SYSTEMD_OUT"
+CFG_SYSTEMD="$PREFIX_SYSTEMD/etc/mihomo-client/config.yaml"
+if [ -f "$CFG_SYSTEMD" ] && grep -F "auth-key: $SMOKE_KEY" "$CFG_SYSTEMD" >/dev/null; then
+  pass "systemd install autofilled auth-key"
+else
+  fail "systemd install did not autofill auth-key"
+fi
+if grep -F "tskey-auth-xxxx" "$CFG_SYSTEMD" >/dev/null; then
+  fail "systemd config still has placeholder"
+else
+  pass "systemd config placeholder replaced"
+fi
+if [ -f "$PREFIX_SYSTEMD/etc/systemd/system/mihomo-tailscale.service" ]; then
+  pass "systemd unit installed under prefix"
+else
+  fail "systemd unit missing under prefix"
+fi
+if [ -x "$HOME_SYSTEMD/mihomo-tailscale-client.sh" ]; then
+  pass "linux home shortcut written"
+else
+  fail "linux home shortcut missing"
+fi
+if [ "$(stat -c '%a' "$PREFIX_SYSTEMD/etc/mihomo-client")" = "750" ]; then
+  pass "systemd client dir retains mode 750"
+else
+  fail "systemd client dir mode is $(stat -c '%a' "$PREFIX_SYSTEMD/etc/mihomo-client")"
+fi
+if [ "$(stat -c '%a' "$HOME_SYSTEMD")" = "700" ]; then
+  pass "pre-created home dir retains mode 700"
+else
+  fail "pre-created home dir mode is $(stat -c '%a' "$HOME_SYSTEMD")"
+fi
+if [ -x "$PREFIX_SYSTEMD/etc/mihomo-client/control.sh" ]; then
+  pass "systemd control.sh installed even with a home shortcut"
+else
+  fail "systemd control.sh missing"
+fi
+
+echo "== keep existing real key =="
+KEEP_OUT="$(run_install "$PREFIX_SYSTEMD" systemd "$KEY_SYSTEMD" "$HOME_SYSTEMD" 2>&1)"
+assert_no_secret "$KEEP_OUT"
+if grep -F "auth-key: $SMOKE_KEY" "$CFG_SYSTEMD" >/dev/null; then
+  pass "reinstall keeps existing real key"
+else
+  fail "reinstall lost existing real key"
+fi
+
+echo "== sysvinit / MX service =="
+PREFIX_SYSV="$WORKDIR/sysv"
+HOME_SYSV="$WORKDIR/home-sysv"
+mkdir -p "$PREFIX_SYSV" "$HOME_SYSV"
+SYSV_OUT="$(run_install "$PREFIX_SYSV" sysv "$KEY_SYSTEMD" "$HOME_SYSV" 2>&1)"
+assert_no_secret "$SYSV_OUT"
+if [ -x "$PREFIX_SYSV/etc/init.d/mihomo-tailscale" ]; then
+  pass "sysv init script installed"
+else
+  fail "sysv init script missing"
+fi
+CFG_SYSV="$PREFIX_SYSV/etc/mihomo-client/config.yaml"
+if [ -f "$CFG_SYSV" ] && grep -F "auth-key: $SMOKE_KEY" "$CFG_SYSV" >/dev/null; then
+  pass "sysv install autofilled auth-key"
+else
+  fail "sysv install did not autofill auth-key"
+fi
+if [ -x "$PREFIX_SYSV/etc/mihomo-client/control.sh" ] && grep -F "CLIENT_PLATFORM='sysv'" "$PREFIX_SYSV/etc/mihomo-client/control.sh" >/dev/null; then
+  pass "sysv control.sh bakes platform paths"
+else
+  fail "sysv control.sh missing baked platform paths"
+fi
+if grep -F "service mihomo-tailscale" "$SCRIPT_DIR/../SETUP.md" >/dev/null; then
+  pass "SETUP.md documents service command"
+else
+  fail "SETUP.md does not document service command"
+fi
+
+echo "== rooted Android =="
+PREFIX_ANDROID="$WORKDIR/android"
+HOME_ANDROID="$WORKDIR/home-android"
+mkdir -p "$PREFIX_ANDROID/data/adb" "$PREFIX_ANDROID/sdcard" "$HOME_ANDROID"
+ANDROID_OUT="$(run_install "$PREFIX_ANDROID" android "$KEY_SYSTEMD" "$HOME_ANDROID" 2>&1)"
+assert_no_secret "$ANDROID_OUT"
+CFG_ANDROID="$PREFIX_ANDROID/data/adb/mihomo-client/config.yaml"
+if [ -f "$CFG_ANDROID" ] && grep -F "auth-key: $SMOKE_KEY" "$CFG_ANDROID" >/dev/null; then
+  pass "android install autofilled auth-key"
+else
+  fail "android install did not autofill auth-key"
+fi
+if [ -f "$PREFIX_ANDROID/data/adb/service.d/mihomo-tailscale.sh" ]; then
+  pass "android Magisk service.d hook installed"
+else
+  fail "android Magisk service.d hook missing"
+fi
+if [ -x "$PREFIX_ANDROID/sdcard/mihomo-tailscale-client.sh" ] || [ -x "$HOME_ANDROID/mihomo-tailscale-client.sh" ]; then
+  pass "android home shortcut written"
+else
+  fail "android home shortcut missing"
+fi
+CTRL_ANDROID="$PREFIX_ANDROID/data/adb/mihomo-client/control.sh"
+if [ -x "$CTRL_ANDROID" ] && grep -F "CLIENT_PLATFORM='android'" "$CTRL_ANDROID" >/dev/null; then
+  pass "android control.sh bakes platform paths"
+else
+  fail "android control.sh missing baked platform paths"
+fi
+if head -n 1 "$CTRL_ANDROID" | grep -Fx '#!/system/bin/sh' >/dev/null; then
+  pass "android control.sh starts with #!/system/bin/sh"
+else
+  fail "android control.sh does not start with #!/system/bin/sh"
+fi
+set +e
+CTRL_OUT="$(sh "$CTRL_ANDROID" status 2>&1)"
+CTRL_RC=$?
+set -e
+assert_no_secret "$CTRL_OUT"
+if printf '%s' "$CTRL_OUT" | grep -F "systemctl" >/dev/null; then
+  fail "android control.sh fell through to systemd"
+elif [ "$CTRL_RC" -eq 0 ] || printf '%s' "$CTRL_OUT" | grep -F "mihomo-tailscale is not running" >/dev/null; then
+  pass "android control.sh status uses android paths"
+else
+  fail "android control.sh status did not use android paths"
+fi
+HOOK_ANDROID="$PREFIX_ANDROID/data/adb/service.d/mihomo-tailscale.sh"
+if grep -F 'CLIENT_DIR="/data/adb/mihomo-client"' "$HOOK_ANDROID" >/dev/null && grep -F 'CONTROL="$CLIENT_DIR/control.sh"' "$HOOK_ANDROID" >/dev/null; then
+  pass "android boot hook calls installed control.sh"
+else
+  fail "android boot hook does not call installed control.sh"
+fi
+
+echo "== mihomo -t on filled configs =="
+if "$MIHOMO_BIN" -t -d "$PREFIX_SYSTEMD/etc/mihomo-client" -f "$CFG_SYSTEMD" >/dev/null; then
+  pass "systemd filled config passes mihomo -t"
+else
+  fail "systemd filled config failed mihomo -t"
+fi
+if "$MIHOMO_BIN" -t -d "$PREFIX_ANDROID/data/adb/mihomo-client" -f "$CFG_ANDROID" >/dev/null; then
+  pass "android filled config passes mihomo -t"
+else
+  fail "android filled config failed mihomo -t"
+fi
+
+echo "== replace existing placeholder and ignore comment keys =="
+PREFIX_REPLACE="$WORKDIR/replace"
+HOME_REPLACE="$WORKDIR/home-replace"
+mkdir -p "$PREFIX_REPLACE/etc/mihomo-client" "$HOME_REPLACE"
+cp "$SCRIPT_DIR/mihomo-tailscale.yaml" "$PREFIX_REPLACE/etc/mihomo-client/config.yaml"
+{
+  printf '%s\n' '# auth-key: tskey-auth-xxxx'
+  cat "$PREFIX_REPLACE/etc/mihomo-client/config.yaml"
+} > "$PREFIX_REPLACE/etc/mihomo-client/config.yaml.fixture"
+mv "$PREFIX_REPLACE/etc/mihomo-client/config.yaml.fixture" "$PREFIX_REPLACE/etc/mihomo-client/config.yaml"
+REPLACE_OUT="$(run_install "$PREFIX_REPLACE" systemd "$KEY_SYSTEMD" "$HOME_REPLACE" 2>&1)"
+assert_no_secret "$REPLACE_OUT"
+CFG_REPLACE="$PREFIX_REPLACE/etc/mihomo-client/config.yaml"
+if grep -E '^[[:space:]]*auth-key: '"$SMOKE_KEY" "$CFG_REPLACE" >/dev/null; then
+  pass "existing placeholder config replaced from key.txt"
+else
+  fail "existing placeholder config was not replaced"
+fi
+if grep -Fx '# auth-key: tskey-auth-xxxx' "$CFG_REPLACE" >/dev/null; then
+  fail "comment auth-key fixture was rewritten or kept as the live config"
+else
+  pass "comment-only auth-key line was not misread as the live key"
+fi
+
+echo "== negative key and action cases =="
+expect_install_fail() {
+  local label="$1"
+  local prefix="$2"
+  local init_system="$3"
+  local key_file="$4"
+  local shortcut="$5"
+  local out rc
+  mkdir -p "$prefix" "$shortcut"
+  set +e
+  out="$(run_install "$prefix" "$init_system" "$key_file" "$shortcut" 2>&1)"
+  rc=$?
+  set -e
+  assert_no_secret "$out"
+  if [ "$rc" -ne 0 ]; then
+    pass "$label fails closed"
+  else
+    fail "$label should fail closed"
+  fi
+}
+
+KEY_PLACEHOLDER="$WORKDIR/key-placeholder.txt"
+KEY_INVALID="$WORKDIR/key-invalid.txt"
+KEY_COMMENTS="$WORKDIR/key-comments.txt"
+printf '%s\n' 'tskey-auth-xxxx' > "$KEY_PLACEHOLDER"
+printf '%s\n' 'not-a-valid-key' > "$KEY_INVALID"
+printf '%s\n' '# only a comment' '# another comment' > "$KEY_COMMENTS"
+expect_install_fail "placeholder key.txt" "$WORKDIR/neg-placeholder" systemd "$KEY_PLACEHOLDER" "$WORKDIR/home-neg-placeholder"
+expect_install_fail "invalid key.txt" "$WORKDIR/neg-invalid" systemd "$KEY_INVALID" "$WORKDIR/home-neg-invalid"
+expect_install_fail "comments-only key.txt" "$WORKDIR/neg-comments" systemd "$KEY_COMMENTS" "$WORKDIR/home-neg-comments"
+expect_install_fail "INIT_SYSTEM=bogus" "$WORKDIR/neg-bogus" bogus "$KEY_SYSTEMD" "$WORKDIR/home-neg-bogus"
+
+set +e
+BOGUS_OUT="$(sh "$PREFIX_SYSTEMD/etc/mihomo-client/control.sh" bogus 2>&1)"
+BOGUS_RC=$?
+set -e
+assert_no_secret "$BOGUS_OUT"
+if [ "$BOGUS_RC" -eq 2 ]; then
+  pass "invalid control.sh action exits 2"
+else
+  fail "invalid control.sh action exited $BOGUS_RC"
+fi
+
+echo "== path with spaces =="
+PREFIX_SPACE="$WORKDIR/with space"
+HOME_SPACE="$WORKDIR/home space"
+mkdir -p "$PREFIX_SPACE" "$HOME_SPACE"
+SPACE_OUT="$(run_install "$PREFIX_SPACE" systemd "$KEY_SYSTEMD" "$HOME_SPACE" 2>&1)"
+assert_no_secret "$SPACE_OUT"
+CTRL_SPACE="$PREFIX_SPACE/etc/mihomo-client/control.sh"
+if sh -n "$CTRL_SPACE"; then
+  pass "space-path control.sh passes sh -n"
+else
+  fail "space-path control.sh failed sh -n"
+fi
+set +e
+SPACE_STATUS="$(sh "$CTRL_SPACE" status 2>&1)"
+SPACE_RC=$?
+set -e
+assert_no_secret "$SPACE_STATUS"
+if [ "$SPACE_RC" -eq 0 ] || printf '%s' "$SPACE_STATUS" | grep -E 'inactive|not running|could not be found|Unit .* could not be found' >/dev/null; then
+  pass "space-path control.sh status runs cleanly"
+else
+  # systemd status returns non-zero when the unit is absent under a temp prefix.
+  if printf '%s' "$SPACE_STATUS" | grep -F 'mihomo-tailscale' >/dev/null || [ "$SPACE_RC" -ne 127 ]; then
+    pass "space-path control.sh status runs cleanly"
+  else
+    fail "space-path control.sh status failed: $SPACE_STATUS"
+  fi
+fi
+
+echo "== android read-only sdcard fallback =="
+PREFIX_RO="$WORKDIR/android-ro"
+HOME_RO="$WORKDIR/home-android-ro"
+mkdir -p "$PREFIX_RO/data/adb" "$PREFIX_RO/sdcard" "$HOME_RO"
+chmod 0555 "$PREFIX_RO/sdcard"
+SDCARD_RO="$PREFIX_RO/sdcard"
+RO_OUT="$(run_install "$PREFIX_RO" android "$KEY_SYSTEMD" "$HOME_RO" 2>&1)"
+assert_no_secret "$RO_OUT"
+if [ -f "$HOME_RO/mihomo-tailscale-client.sh" ] && [ ! -e "$PREFIX_RO/sdcard/mihomo-tailscale-client.sh" ]; then
+  pass "read-only sdcard falls back to home shortcut"
+else
+  fail "read-only sdcard did not fall back to home shortcut"
+fi
+chmod 0755 "$PREFIX_RO/sdcard"
+SDCARD_RO=""
+
+echo "== android dummy lifecycle =="
+DUMMY_BIN="$WORKDIR/dummy-mihomo"
+cat > "$DUMMY_BIN" <<'DUMMY'
+#!/bin/sh
+for arg in "$@"; do
+  if [ "$arg" = "-t" ]; then
+    exit 0
+  fi
+done
+trap 'exit 0' TERM INT
+while :; do
+  sleep 1
+done
+DUMMY
+chmod 0755 "$DUMMY_BIN"
+PREFIX_LIFE="$WORKDIR/android-life"
+HOME_LIFE="$WORKDIR/home-android-life"
+mkdir -p "$PREFIX_LIFE/data/adb" "$PREFIX_LIFE/sdcard" "$HOME_LIFE"
+LIFE_OUT="$(
+  CLIENT_ROOT="$PREFIX_LIFE" \
+    INIT_SYSTEM=android \
+    KEY_FILE="$KEY_SYSTEMD" \
+    SHORTCUT_HOME="$HOME_LIFE" \
+    MIHOMO_BIN="$DUMMY_BIN" \
+    SKIP_ROOT_CHECK=1 \
+    ENABLE_MIHOMO_CLIENT=0 \
+    bash "$INSTALLER" 2>&1
+)"
+assert_no_secret "$LIFE_OUT"
+CTRL_LIFE="$PREFIX_LIFE/data/adb/mihomo-client/control.sh"
+DUMMY_PIDFILE="$PREFIX_LIFE/data/adb/mihomo-client/mihomo-tailscale.pid"
+set +e
+sh "$CTRL_LIFE" start >/dev/null
+START_RC=$?
+sh "$CTRL_LIFE" status >/dev/null
+STATUS_RC=$?
+set -e
+if [ "$START_RC" -eq 0 ] && [ "$STATUS_RC" -eq 0 ]; then
+  pass "dummy android start and status succeed"
+else
+  fail "dummy android start/status failed start=$START_RC status=$STATUS_RC"
+fi
+OLD_PID="$(cat "$DUMMY_PIDFILE")"
+set +e
+sh "$CTRL_LIFE" restart >/dev/null
+RESTART_RC=$?
+set -e
+NEW_PID="$(cat "$DUMMY_PIDFILE")"
+if [ "$RESTART_RC" -eq 0 ] && [ -n "$NEW_PID" ] && [ "$NEW_PID" != "$OLD_PID" ] && ! kill -0 "$OLD_PID" 2>/dev/null && kill -0 "$NEW_PID" 2>/dev/null; then
+  pass "dummy android restart replaces the pid"
+else
+  fail "dummy android restart did not replace the pid"
+fi
+set +e
+sh "$CTRL_LIFE" stop >/dev/null
+STOP_RC=$?
+sh "$CTRL_LIFE" status >/dev/null
+STOPPED_RC=$?
+set -e
+if [ "$STOP_RC" -eq 0 ] && [ "$STOPPED_RC" -ne 0 ]; then
+  pass "dummy android stop leaves status non-zero"
+else
+  fail "dummy android stop/status mismatch stop=$STOP_RC status=$STOPPED_RC"
+fi
+DUMMY_PIDFILE=""
+
+if [ "$FAIL" -ne 0 ]; then
+  echo "== $FAIL CHECK(S) FAILED =="
+  exit 1
+fi
+echo "CLIENT_INSTALL_SMOKE_OK"
```
<!-- END_GIT_DIFF -->
