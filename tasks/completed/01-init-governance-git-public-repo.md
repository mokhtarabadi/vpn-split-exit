# Task 01: Init governance, gitignore, git and public repo without creds

**File:** `tasks/qa/01-init-governance-git-public-repo.md`
**Source:** manager
**Type:** feature
**Status:** in-progress
**Submitted:** 2026-12-09T09:18:33Z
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
```diff
diff --git a/.gitignore b/.gitignore
new file mode 100644
index 0000000..4088f58
--- /dev/null
+++ b/.gitignore
@@ -0,0 +1,26 @@
+# Secrets — never commit the real Proton download (contains WireGuard PrivateKey).
+proton/proton.conf
+proton/*.key
+*.key
+.env
+.env.*
+
+# Release artifacts / binaries (fetch via release + checksums.txt).
+*.zip
+staging/usque
+staging/*.zip
+
+# Editor / OS noise.
+.DS_Store
+*.swp
+*~
+
+# Goal plugin runtime state (external scratch, never task truth).
+.opencode/goals/
+.opencode/goal-state.json
+.opencode/goal-evidence.json
+.opencode/STOP_GOAL
+STOP_GOAL
+
+# Brain session transcripts.
+tasks/.sessions/
diff --git a/AGENTS.md b/AGENTS.md
new file mode 100644
index 0000000..e5e5fd5
--- /dev/null
+++ b/AGENTS.md
@@ -0,0 +1,65 @@
+# AGENTS.md — vpn-split-exit
+
+> Read this file first before any execution. Then read `docs/conventions.md`.
+> `DESIGN.md`, `docs/architecture.md`, `docs/data_model.md` are absent in this project (no app layers) — skipped per Absent-File Policy, never hallucinated.
+
+## Project
+
+Headless-Linux split-exit: Proton WireGuard (Google-only split) + usque WARP nativetun (rest) + Tailscale exit node.
+Slices: `proton/` (WireGuard split tunnel), `usque/` (WARP hooks + units), `staging/` (third-party binary + checksums, upstream README kept as-is).
+
+## Core File Locations
+
+- `AGENTS.md` (this file), `docs/conventions.md`
+- Kanban: `tasks/backlog`, `tasks/in-progress`, `tasks/qa`, `tasks/completed`, `tasks/archive`
+- Slice docs: `proton/README.md` + `proton/DECISIONS.md`, `usque/README.md` + `usque/DECISIONS.md`, `staging/DECISIONS.md`
+- `DESIGN.md`, `docs/architecture.md`, `docs/data_model.md`: absent, skipped.
+
+## Task Management & OpenCode Rules
+
+- Decentralized tasks only: one file per task in Kanban lanes. Never create `TODO.md` or `STATE.md`.
+- Before creating tasks, load `kanban-lifecycle` skill. Before implementation, load every matching stack skill (this repo: shell/DSP discipline only; no app-stack skill matched — recorded in Verification Evidence).
+- Complex bugs/deadlocks/silent failures: load `debug-instrumentation`, do not guess.
+- Memory: at task start call `search_memory`/`list_namespaces` for hidden quirks.
+- Sibling inspection: before editing code in `proton/`, `usque/`, `staging/`, read that slice's `README.md` + `DECISIONS.md`; update them when contracts or decisions change.
+- No-Manual-DTO: no shared-schema contract exists here; write concrete shell directly, do not invent a shared package.
+- Edit discipline: native `edit`/`write` tools only. Never use python/shell/heredoc/`sed -i` to create or modify files. Shell stays read-only for file content (grep, cat, diff, ls, git status). Non-unique anchor fails loudly.
+- Shell non-interactive only: `set -euo pipefail` on every script, non-interactive flags, no editors/pagers/interactive modes. Never pipe passwords to `sudo -S`.
+- DSP + ledger + SOLID + datetime rules live in `docs/conventions.md` and bind every change.
+
+## Zero-Autonomous-Commit (ZAC)
+
+- `git add`, `git commit`, `git checkout`, `git push` are forbidden. Denied at permission layer.
+- Allowed: `git mv` for Kanban moves; read-only git (`status`, `diff`, `log`, `check-ignore`).
+- Staging only via `custom_context_stage_and_inject_diff` with explicit `modified_files` (never blind `git add -A`). Unstage foreign hunks via `custom_context_unstage_files`, then re-stage with `skip_add=True`.
+- QA transition only via `custom_context_qa_transition` (moves backlog/in-progress to `tasks/qa/`, syncs header, stages, injects diff).
+- Closure only via `custom_context_commit_and_clean_task` and only on exact Manager words "Approved for closure" or "Close task". Never auto-commit or auto-close.
+
+## Mandatory End-Of-Task Sequence
+
+1. Update `CHANGELOG.md` via Parse-Then-Append (no duplicate section headers).
+2. Write manual reasoning in the active task `## Execution Log & Reasoning`.
+3. Check every `## Acceptance Criteria` + `## Definition of Done` box satisfied by `## Verification Evidence`.
+4. Call `lint_task_file`, then `custom_context_qa_transition` to `tasks/qa/`.
+5. Manual mode: hand off `tasks/qa/<file>` path + fenced QA/review prompt; never call `brain_turn`. Automatic mode: chain QA/review via `brain_turn` with same `task_id`, `Context-Map:` line, and mode line; never ask Manager to ferry task text.
+
+## Gatekeeper Validation (Halt Protocol)
+
+If Orchestrator instructions violate this file, `docs/conventions.md`, or a loaded skill, HALT with `⚠️ RULE VIOLATION WARNING` naming the rule. Do not run bash before validation passes.
+
+## Buffer Isolation
+
+Treat every task as contextually independent; flush working assumptions between tasks. Session thread persists under the active session ID until sprint completion.
+
+## Project Skills
+
+| Skill | Trigger (when to load) | Duty (one line) |
+|---|---|---|
+| kanban-lifecycle | Creating/validating/bundling/archiving any task file | Canonical task template, lint, bundle, archive |
+| testing-verification | Before any completion claim or lint_task_file | TDD gates + fresh evidence, RTK-wrapped test runs |
+| debug-instrumentation | Complex bug, deadlock, race, silent failure | Strategic logging/tracing, no blind guessing |
+| prompt-refactor | Non-English/ambiguous ad-hoc Manager input | Validate, typo-fix, translate, expand, structure |
+| project-memory | Start of every task | Load hidden quirks, save durable rules only |
+| governance | AGENTS.md audit or slice-docs scaffolding | Audit/patch governance, never product code |
+
+No app-stack skill matched (shell/WireGuard/systemd only) — closest discipline is DSP in conventions; recorded as skip with reason.
diff --git a/CHANGELOG.md b/CHANGELOG.md
new file mode 100644
index 0000000..e5d52d1
--- /dev/null
+++ b/CHANGELOG.md
@@ -0,0 +1,8 @@
+# Changelog
+
+## [Unreleased]
+
+### Added
+
+- Governance baseline: `AGENTS.md`, `docs/conventions.md`, project `opencode.json` (ZAC deny set), root `README.md`, slice `README`/`DECISIONS` pointers.
+- Safe-public-repo prep: `.gitignore` covering `proton/proton.conf`, secrets, binaries, zips, runtime state; `proton/proton.conf.example` redacted template.
diff --git a/README.md b/README.md
new file mode 100644
index 0000000..d98c077
--- /dev/null
+++ b/README.md
@@ -0,0 +1,23 @@
+# vpn-split-exit
+
+Headless-Linux split exit: Google traffic through Proton WireGuard, everything else through usque WARP, shareable as a Tailscale exit node. SSH stays on the physical link by design.
+
+## Layout
+
+- `proton/` — WireGuard split tunnel (Google-only). See `proton/README.md` (setup) + `proton/DECISIONS.md`.
+- `usque/` — WARP nativetun unit + connect/disconnect route hooks. See `usque/README.md` + `usque/DECISIONS.md`.
+- `staging/` — third-party usque release artifacts + checksums. Upstream README kept as-is. See `staging/DECISIONS.md`.
+- `tasks/` — Kanban task files (source of truth).
+
+## Quick start
+
+1. Download a Proton WireGuard config to `proton/proton.conf` (never commit it — see `.gitignore`).
+2. `DRY_RUN=1 bash proton/render-config.sh` (key masked preview).
+3. `sudo bash proton/install-service.sh`, then `sudo bash proton/status.sh`.
+4. For the full split exit: `sudo bash usque/install-root.sh`, verify with `sudo bash usque/probe-split.sh`.
+
+## Safety
+
+- `proton/proton.conf` holds a WireGuard private key (`600`, gitignored, never sent in chat).
+- Rotating a leaked config means generating a new one in the Proton panel.
+- Hands never `git add/commit/push`; user pushes manually after verifying `git status`.
diff --git a/docs/conventions.md b/docs/conventions.md
new file mode 100644
index 0000000..2dd2b84
--- /dev/null
+++ b/docs/conventions.md
@@ -0,0 +1,33 @@
+# Conventions — vpn-split-exit
+
+## Universal DateTime Standard
+
+UTC at rest; ISO-8601 with offset at API boundaries; inject clocks in scripts that timestamp; dual-representation for future events; infrastructure runs `TZ=UTC`.
+
+## SOLID Programming Guidelines
+
+SRP one reason to change per script; OCP extend via new hook/script not edits to working paths; LSP hooks stay interchangeable; ISP small focused scripts; DIP depend on `render-config.sh` output contract, not internals. Pragmatic guardrails: no speculative abstractions, no cleanup beyond scope.
+
+## Universal Financial Ledger Standard
+
+No financial mutations in this repo. If ever added: snapshot-on-write, `$ifNull` precedence, discrepancy alerting, deep config merging.
+
+## Defensive Shell Protocol (DSP)
+
+- Every `*.sh` starts `set -euo pipefail` (plus `-u` safe reads).
+- Never mask data-command errors with `2>/dev/null` except reachability probes where failure is the signal (curl/status paths) — and then handle the failure branch explicitly.
+- Never `echo` secrets; mask keys (`PrivateKey=<redacted>` in DRY_RUN).
+- Idempotent scripts: safe to re-run (`install-service.sh`, `install-root.sh`, hooks use `ip route replace`).
+- Sidecar isolation: generated system files (`/etc/wireguard/proton.conf`, `/etc/usque/*`, systemd drop-ins) are sidecars, never edited in place.
+
+## Living Folder Docs Standard
+
+Each slice keeps colocated `README.md` + `DECISIONS.md` with code pointers. One-line pointer at top of primary scripts: `# Sibling Docs: <slice>/README.md | Decisions: <slice>/DECISIONS.md`. Sync rule: domain or contract change updates sibling docs in the same change.
+
+## Edit Tool Discipline
+
+Native `edit`/`write` tools only for creating or modifying files. Banned for edits: python, shell, heredocs, `sed -i`. Shell stays read-only for file content (grep, cat, diff, ls, git status). Non-unique anchors fail loudly, never forced.
+
+## Verification
+
+Test-suite runs start with `rtk test <cmd>`; on failure re-run raw for diagnostics. `bash -n` for every edited shell script. `git check-ignore -v` for every secret path before any staging. No completion claim without exit 0 + recorded evidence.
diff --git a/opencode.json b/opencode.json
new file mode 100644
index 0000000..e288f8f
--- /dev/null
+++ b/opencode.json
@@ -0,0 +1,19 @@
+{
+  "$schema": "https://opencode.ai/config.json",
+  "default_agent": "general",
+  "instructions": ["AGENTS.md", "docs/conventions.md"],
+  "formatter": false,
+  "lsp": false,
+  "permission": {
+    "shell": {
+      "git add": "deny",
+      "git add *": "deny",
+      "git checkout": "deny",
+      "git checkout *": "deny",
+      "git commit": "deny",
+      "git commit *": "deny",
+      "git push": "deny",
+      "git push *": "deny"
+    }
+  }
+}
diff --git a/proton/DECISIONS.md b/proton/DECISIONS.md
new file mode 100644
index 0000000..0b7136e
--- /dev/null
+++ b/proton/DECISIONS.md
@@ -0,0 +1,15 @@
+# Architectural Decisions: proton
+
+## [2026-12-09] ADR-001: Initial Slice Baseline
+
+- **Context:** Baseline documentation initialized via governance.
+- **Decision:** Adopting Living Folder Docs standard for this component.
+- **Consequences:** All future structural or contract changes must be recorded here.
+- **Rollback:** N/A (baseline adoption).
+
+## [2026-12-09] ADR-002: Google-only split keeps SSH alive
+
+- **Context:** Headless host over plain SSH, no console fallback.
+- **Decision:** `render-config.sh` narrows AllowedIPs to Google v4+v6 CIDRs; systemd drop-in re-renders before `wg-quick` reads config; failure keeps tunnel down instead of installing a full tunnel.
+- **Consequences:** SSH default route untouched; Google additions require editing `GOOGLE_CIDRS`/`GOOGLE_IPV6`.
+- **Rollback:** Re-run `install-service.sh` after editing ranges.
diff --git a/proton/README.md b/proton/README.md
new file mode 100644
index 0000000..487ffd3
--- /dev/null
+++ b/proton/README.md
@@ -0,0 +1,23 @@
+# Slice: proton
+
+## Duties
+
+Google-only Proton WireGuard split tunnel: render full-tunnel Proton download into `/etc/wireguard/proton.conf` with Google CIDRs, keep SSH on the physical default route.
+
+## Files
+
+- `SETUP.md` — full setup, reuse, uninstall, troubleshooting guide.
+- `render-config.sh` — rewrites AllowedIPs to Google v4+v6, drops DNS, keeps dual-stack Address. Supports `DRY_RUN=1` masked preview.
+- `up.sh` / `down.sh` — manual bring-up/teardown (systemd owns the normal path).
+- `status.sh` — one-screen unit/handshake/route/reachability state.
+- `probe-egress.sh` — one-shot proof of tunnel exit IP via temporary 1.1.1.1 route.
+- `install-service.sh` — installs systemd drop-in, enables boot persistence.
+- `systemd/10-split-tunnel.conf.in` — drop-in template re-rendering config before `wg-quick` reads it.
+- `proton.conf` — real Proton download with PrivateKey. SECRET, gitignored, `600`. Never commit.
+- `proton.conf.example` — redacted shape reference (no keys).
+
+## Key Risks & Invariants
+
+- Full-tunnel `AllowedIPs 0.0.0.0/0` kills SSH on headless hosts; rendered config must stay Google-scoped.
+- `/etc/wireguard/proton.conf` is a sidecar regenerated from `proton.conf`; never hand-edit it.
+- `DNS` line must stay dropped (no resolved/NetworkManager), `/etc/resolv.conf` untouched.
diff --git a/proton/SETUP.md b/proton/SETUP.md
new file mode 100644
index 0000000..273631c
--- /dev/null
+++ b/proton/SETUP.md
@@ -0,0 +1,176 @@
+# Proton VPN — Google-only split tunnel
+
+A small, self-contained setup that routes **only Google traffic** through a Proton
+VPN WireGuard tunnel on a headless Linux host reached over plain SSH.
+
+The reason for a split tunnel here is safety, not preference: this host has no
+Tailscale and no console fallback, so a normal Proton config (`AllowedIPs =
+0.0.0.0/0`) would replace the default route and drop the SSH session the moment
+the tunnel came up. Restricting `AllowedIPs` to Google's address space keeps the
+host's own default route intact.
+
+## Files
+
+| File                            | Purpose                                                           |
+| ------------------------------- | ----------------------------------------------------------------- |
+| `proton.conf`                   | Proton WireGuard download, untouched. **Contains a private key.** |
+| `render-config.sh`              | Rewrites it into `/etc/wireguard/proton.conf` (split tunnel).     |
+| `up.sh`                         | Manual bring-up: render, then `wg-quick up proton`.               |
+| `down.sh`                       | Manual teardown (stops the unit if systemd owns the tunnel).      |
+| `status.sh`                     | One-screen state: unit, handshake, routes, reachability.          |
+| `probe-egress.sh`               | Proves the exit IP by temporarily tunnelling 1.1.1.1, then reverts. |
+| `install-service.sh`            | Installs the systemd drop-in and enables boot persistence.        |
+| `systemd/10-split-tunnel.conf.in` | Drop-in template: re-render config before `wg-quick` reads it.  |
+
+## Requirements
+
+- Linux with systemd, `wireguard-tools` installed (`wg`, `wg-quick`), root access.
+- A Proton account. The **free** plan allows downloading WireGuard configs.
+- No `systemd-resolved` or `NetworkManager` needed; the DNS line is dropped on
+  purpose so `wg-quick` never touches `/etc/resolv.conf`.
+
+## Setup on a new machine
+
+1. **Download a config.** In `account.protonvpn.com` → Downloads → WireGuard
+   configuration, pick a server and download the `.conf` file. Do not copy the
+   text out of a browser window: narrow columns break long lines and produce an
+   unusable config (the `[Peer]` header ends up glued to the `DNS` line).
+
+2. **Place it and install the tools.**
+
+   ```bash
+   sudo apt update && sudo apt install -y wireguard-tools
+   scp <file>.conf user@host:~/vpn/proton/proton.conf
+   ```
+
+3. **Preview the rewrite** (no root, private key masked):
+
+   ```bash
+   DRY_RUN=1 bash ~/vpn/proton/render-config.sh
+   ```
+
+4. **Install the service** (renders the config, enables boot start, starts now):
+
+   ```bash
+   sudo bash ~/vpn/proton/install-service.sh
+   ```
+
+5. **Verify.**
+
+   ```bash
+   sudo bash ~/vpn/proton/status.sh
+   sudo bash ~/vpn/proton/probe-egress.sh   # exit IP as the internet sees it
+   ```
+
+## Daily use
+
+```bash
+systemctl status wg-quick@proton        # state
+sudo systemctl restart wg-quick@proton  # reconnect
+sudo systemctl stop wg-quick@proton     # disconnect (or: sudo bash down.sh)
+sudo bash status.sh                     # everything at a glance
+```
+
+`up.sh` / `down.sh` still work for a one-off run without systemd, but the unit is
+the normal path. `down.sh` stops the unit when systemd owns the tunnel, so the
+interface and systemd never disagree.
+
+## How the split tunnel is built
+
+`render-config.sh` reads the Proton download and writes a new config:
+
+- `AllowedIPs` → 16 Google IPv4 ranges (Search, Gstatic, Google APIs, Cloud
+  frontends) instead of `0.0.0.0/0`.
+- `Address` → `10.2.0.2/32` only (the IPv6 inner address is dropped).
+- `DNS` → removed, so `wg-quick` does not rewrite `/etc/resolv.conf`.
+- Everything else (keys, `Endpoint`, `PersistentKeepalive`) is passed through
+  unchanged.
+
+`wg-quick` then adds one route per Google range via `proton` and leaves the
+default route on the physical interface.
+
+### Adding ranges
+
+Edit the `GOOGLE_CIDRS` array in `render-config.sh`, then:
+
+```bash
+sudo bash install-service.sh    # re-renders and restarts
+```
+
+`up.sh` prints every resolved Google IP next to its route and flags
+`WARN not-tunneled` when a hostname resolves outside the list, which is the
+quickest way to notice a missing range. `antigravity.google` (`34.111.134.1`) is
+deliberately left direct: it only serves the site and the install script.
+
+## Split exit: Proton (Google/Spotify) + WARP (rest) via usque + Tailscale
+
+New layout lives in `../usque/` (staged, needs one root run):
+
+- `usque-nativetun.service` — system unit for `usque nativetun` (personal
+  WARP, MASQUE over IPv4 underlay, TUN carries v4+v6). No routes by design;
+  routing is installed by the hooks below.
+- `usque-up.sh` / `usque-down.sh` — `--on-connect`/`--on-disconnect` hooks.
+  Up-hook pins (gateway, WARP endpoint, Proton endpoint, established SSH
+  peers) via ens3 FIRST, then flips default v4+v6 through the tunnel and
+  re-asserts Proton specifics. Down-hook restores the ens3 default.
+- `install-root.sh` — one root bootstrap: installs the staged usque v4.2.1
+  binary, registers personal WARP (`--name`, skips if configured), enables
+  the unit, re-renders Proton (Google+Spotify, v4+v6) and restarts it, then
+  installs Tailscale and advertises the exit node (`--authkey` or manual
+  `tailscale up --advertise-exit-node` + admin-console approval).
+- `probe-split.sh` — verification: google/spotify routes via proton,
+  defaults via the WARP tun, interface-bound egress checks (Proton US via
+  ipinfo, WARP via Cloudflare trace), unit states.
+
+`render-config.sh` renders 16 Google v4 + 14 Google v6 CIDRs, keeps the
+dual-stack inner `Address`, and still strips `DNS`. Spotify is intentionally
+not included (no official feed; measured 2026-12-09: live endpoints are
+Fastly/Akamai/GCP and the legacy list missed them) — it rides WARP with
+everything else.
+
+Status 2026-12-09: implemented and verified (`../usque/probe-split.sh`
+ALL-CHECKS-PASSED as root). Details and rollback in `../usque/README.md`.
+Still manual: `sudo tailscale up --advertise-exit-node` (interactive login),
+admin-console exit-node approval, peer spot-check.
+
+## Security notes
+
+- `proton.conf` contains the WireGuard private key. Keep it `600`, never commit
+  it, and never send it in chat or through a messenger.
+- If a config is ever pasted into a terminal, chat, or log, **delete it in the
+  Proton panel and generate a new one** — rotation is the only real fix.
+- A zip of this folder for reuse should always exclude `proton.conf`; a new
+  machine needs its own config anyway.
+- Proton free servers are datacenter IPs. Signing a Google account in from one
+  can trigger an extra verification step; that is Google's risk engine, not a
+  misconfiguration.
+
+## Reuse on another machine
+
+Copy the folder without the config, then follow **Setup** steps 1–5:
+
+```bash
+rsync -av --exclude proton.conf ~/vpn/proton/ other-host:~/vpn/proton/
+```
+
+If the folder lives somewhere else, `install-service.sh` rewrites the drop-in
+path from its own location, so no manual editing is needed.
+
+## Uninstall
+
+```bash
+sudo systemctl disable --now wg-quick@proton
+sudo rm -rf /etc/systemd/system/wg-quick@proton.service.d
+sudo systemctl daemon-reload
+sudo rm -f /etc/wireguard/proton.conf
+```
+
+## Troubleshooting
+
+| Symptom                                | Cause and fix                                                                 |
+| -------------------------------------- | ----------------------------------------------------------------------------- |
+| `latest handshake` stays empty         | UDP to the endpoint is blocked. Try another Proton server or a different port. |
+| SSH session dies after bringing it up  | A full-tunnel config got used. Run `render-config.sh` again and restart; use console/VNC to recover. |
+| Google returns `403` but `404` via tunnel | The direct IP is refused and the tunnel IP is accepted. That is the tunnel working. |
+| `AllowedIPs` shows `0.0.0.0/0`         | Someone overwrote `/etc/wireguard/proton.conf`. The drop-in re-renders it on the next unit start; run `install-service.sh` to fix it immediately. |
+| Tunnel up, Google still direct         | The hostname resolves outside `GOOGLE_CIDRS`. Check the `WARN not-tunneled` lines and add the range. |
diff --git a/proton/down.sh b/proton/down.sh
new file mode 100755
index 0000000..9c0b216
--- /dev/null
+++ b/proton/down.sh
@@ -0,0 +1,29 @@
+#!/usr/bin/env bash
+# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
+# Tear down the Proton WireGuard tunnel.
+#
+#   sudo bash down.sh
+#
+# If the systemd unit owns the tunnel, this stops the unit (so systemd state and
+# the interface do not disagree); otherwise it falls back to wg-quick.
+set -euo pipefail
+
+IFACE=proton
+UNIT="wg-quick@${IFACE}.service"
+
+[[ $EUID -eq 0 ]] || {
+	printf 'error: run as root (sudo bash %s)\n' "$0" >&2
+	exit 1
+}
+
+if systemctl is-active --quiet "$UNIT" 2>/dev/null; then
+	printf 'stopping %s\n' "$UNIT"
+	systemctl stop "$UNIT"
+elif wg show "$IFACE" >/dev/null 2>&1; then
+	wg-quick down "$IFACE"
+else
+	printf 'tunnel %s is not up\n' "$IFACE"
+fi
+
+printf '\n--- egress after teardown ---\n'
+curl -s --max-time 12 https://ipinfo.io/json || printf 'egress check failed\n'
diff --git a/proton/install-service.sh b/proton/install-service.sh
new file mode 100755
index 0000000..f8f1c02
--- /dev/null
+++ b/proton/install-service.sh
@@ -0,0 +1,67 @@
+#!/usr/bin/env bash
+# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
+# Install and enable the boot-persistent Proton split tunnel.
+#
+#   sudo bash install-service.sh
+#
+# Uses the distribution unit wg-quick@.service with a drop-in that re-renders
+# /etc/wireguard/proton.conf before wg-quick reads it. Re-running this script is
+# safe: it refreshes the drop-in, re-renders the config and restarts the unit.
+set -euo pipefail
+
+DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
+IFACE=proton
+UNIT="wg-quick@${IFACE}.service"
+DROPIN_DIR="/etc/systemd/system/${UNIT}.d"
+TEMPLATE="$DIR/systemd/10-split-tunnel.conf.in"
+
+die() {
+	printf 'error: %s\n' "$*" >&2
+	exit 1
+}
+
+[[ $EUID -eq 0 ]] || die "run as root (sudo bash $0)"
+command -v systemctl >/dev/null 2>&1 || die "systemd not available"
+command -v wg-quick >/dev/null 2>&1 || die "wireguard-tools missing: sudo apt install -y wireguard-tools"
+[[ -f $DIR/proton.conf ]] || die "no Proton config at $DIR/proton.conf — download one from account.protonvpn.com"
+[[ -f $TEMPLATE ]] || die "missing template $TEMPLATE"
+systemctl cat "$UNIT" >/dev/null 2>&1 || die "unit $UNIT not found (is wireguard-tools installed?)"
+
+bash "$DIR/render-config.sh" "$DIR/proton.conf"
+
+install -d -m 755 "$DROPIN_DIR"
+sed "s|@DIR@|$DIR|g" "$TEMPLATE" >"$DROPIN_DIR/10-split-tunnel.conf"
+chmod 644 "$DROPIN_DIR/10-split-tunnel.conf"
+
+systemctl daemon-reload
+
+# Hand ownership to systemd: drop a tunnel started manually by up.sh.
+if wg show "$IFACE" >/dev/null 2>&1; then
+	printf 'taking over the manual tunnel\n'
+	wg-quick down "$IFACE" >/dev/null 2>&1 || true
+fi
+
+systemctl enable "$UNIT" >/dev/null
+systemctl restart "$UNIT"
+sleep 3
+
+printf '\n--- installed ---\n'
+printf 'enabled: %s\n' "$(systemctl is-enabled "$UNIT" 2>/dev/null || echo unknown)"
+printf 'active : %s\n' "$(systemctl is-active "$UNIT" 2>/dev/null || echo unknown)"
+printf 'unit   : %s\n' "$UNIT"
+printf 'dropin : %s\n' "$DROPIN_DIR/10-split-tunnel.conf"
+
+printf '\n--- tunnel ---\n'
+wg show "$IFACE" 2>/dev/null | sed -n '1,14p' || printf 'interface not up\n'
+
+printf '\n--- routes ---\n'
+printf 'default          : %s\n' "$(ip route show default | head -1)"
+printf 'google route cnt : %s\n' "$(ip route 2>/dev/null | grep -c "dev $IFACE")"
+printf '142.250.190.78   : %s\n' "$(ip route get 142.250.190.78 2>/dev/null | head -1)"
+
+printf '\n--- reachability ---\n'
+for host in generativelanguage.googleapis.com accounts.google.com; do
+	printf '%-38s %s\n' "$host" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 12 "https://$host" || echo fail)"
+done
+
+printf '\nreboot to confirm persistence, or run: systemctl restart %s\n' "$UNIT"
diff --git a/proton/probe-egress.sh b/proton/probe-egress.sh
new file mode 100755
index 0000000..f36d4e4
--- /dev/null
+++ b/proton/probe-egress.sh
@@ -0,0 +1,44 @@
+#!/usr/bin/env bash
+# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
+# One-shot proof: what IP does the internet see when traffic exits the Proton tunnel?
+# Temporarily adds 1.1.1.1 to the peer's AllowedIPs and routes it via the tunnel,
+# asks Cloudflare's trace endpoint, then restores the Google-only configuration.
+#
+# Run as root: sudo bash /home/mohammad/vpn/proton/probe-egress.sh
+set -euo pipefail
+
+IFACE=proton
+CONF=/etc/wireguard/proton.conf
+
+[[ $EUID -eq 0 ]] || {
+	printf 'error: run as root\n' >&2
+	exit 1
+}
+wg show "$IFACE" >/dev/null 2>&1 || {
+	printf 'error: %s is not up\n' "$IFACE" >&2
+	exit 1
+}
+
+PUB=$(wg show "$IFACE" peers | head -1)
+ORIG=$(sed -n 's/^AllowedIPs = //p' "$CONF" | head -1)
+[[ -n $PUB && -n $ORIG ]] || {
+	printf 'error: cannot read peer or AllowedIPs\n' >&2
+	exit 1
+}
+
+cleanup() {
+	ip route del 1.1.1.1/32 dev "$IFACE" 2>/dev/null || true
+	wg set "$IFACE" peer "$PUB" allowed-ips "$ORIG"
+}
+trap cleanup EXIT
+
+wg set "$IFACE" peer "$PUB" allowed-ips "$ORIG, 1.1.1.1/32"
+ip route add 1.1.1.1/32 dev "$IFACE"
+sleep 1
+
+printf -- '--- egress through tunnel ---\n'
+curl -s --max-time 15 https://1.1.1.1/cdn-cgi/trace | grep -E '^(ip|loc|colo|warp)=' || printf 'trace failed\n'
+
+printf -- '\n--- handshake / transfer ---\n'
+wg show "$IFACE" latest-handshakes
+wg show "$IFACE" transfer
diff --git a/proton/proton.conf.example b/proton/proton.conf.example
new file mode 100644
index 0000000..0a74fe3
--- /dev/null
+++ b/proton/proton.conf.example
@@ -0,0 +1,11 @@
+# Example shape only — never a real key. Copy to proton/proton.conf via a fresh Proton download.
+[Interface]
+# Get these three lines from account.protonvpn.com → Downloads → WireGuard configuration.
+PrivateKey = <redacted-get-from-proton-panel>
+Address = 10.2.0.2/32
+DNS = 10.2.0.1
+
+[Peer]
+PublicKey = <redacted-get-from-proton-panel>
+AllowedIPs = 0.0.0.0/0
+Endpoint = <redacted-get-from-proton-panel>:51820
diff --git a/proton/render-config.sh b/proton/render-config.sh
new file mode 100755
index 0000000..6726073
--- /dev/null
+++ b/proton/render-config.sh
@@ -0,0 +1,112 @@
+#!/usr/bin/env bash
+# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
+# Render the Proton WireGuard config into a Google-only split tunnel.
+#
+#   src  : Proton download, full tunnel (AllowedIPs 0.0.0.0/0)
+#   dest : /etc/wireguard/proton.conf, Google CIDRs only
+#
+# Usage:
+#   sudo bash render-config.sh [src] [dest]
+#   DRY_RUN=1 bash render-config.sh [src]      # print result, private key masked
+#
+# Google-only split: 16 Google IPv4 + 14 Google IPv6 ranges go through the
+# tunnel; everything else, including the SSH session and cloudflared,
+# keeps using the host default route (which the usque hook points at WARP).
+# The DNS line is dropped because this host has no systemd-resolved or
+# NetworkManager, so wg-quick must not rewrite /etc/resolv.conf.
+# (Spotify was tried here and removed: no official feed, live traffic is
+# Fastly/Akamai/GCP and mostly missed the legacy list. See ../usque/README.)
+set -euo pipefail
+
+DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
+SRC="${1:-$DIR/proton.conf}"
+DEST="${2:-/etc/wireguard/proton.conf}"
+DRY_RUN="${DRY_RUN:-0}"
+
+# Google-owned IPv4 ranges (Search, Gstatic, Google APIs, Cloud frontends).
+GOOGLE_CIDRS=(
+	142.250.0.0/15
+	172.217.0.0/16
+	216.58.192.0/19
+	216.239.32.0/19
+	74.125.0.0/16
+	209.85.128.0/17
+	108.177.0.0/17
+	173.194.0.0/16
+	64.233.160.0/19
+	66.102.0.0/20
+	66.249.64.0/19
+	72.14.192.0/18
+	207.126.144.0/20
+	35.190.0.0/17
+	35.191.0.0/16
+	34.128.0.0/10
+)
+
+# Google IPv6 ranges (subset of https://www.gstatic.com/ipranges/goog.json,
+# refreshed 2026-12-09; covers Search/frontends/GCP the same way as above).
+GOOGLE_IPV6=(
+	2001:4860::/32
+	2404:6800::/32
+	2404:f340::/32
+	2600:1900::/29
+	2605:ef80::/32
+	2606:40::/32
+	2606:73c0::/32
+	2607:f8b0::/32
+	2620:11a:a000::/40
+	2620:120:e000::/40
+	2800:3f0::/32
+	2a00:1450::/32
+	2a03:ace0::/32
+	2c0f:fb50::/32
+)
+
+die() {
+	printf 'error: %s\n' "$*" >&2
+	exit 1
+}
+
+[[ -f $SRC ]] || die "no config at $SRC — download one from account.protonvpn.com"
+grep -q '^\[Interface\]' "$SRC" || die "$SRC has no [Interface] section"
+grep -q '^\[Peer\]' "$SRC" || die "$SRC has no [Peer] section"
+
+ALLOWED_ALL=$(
+	{
+		printf '%s\n' "${GOOGLE_CIDRS[@]}"
+		printf '%s\n' "${GOOGLE_IPV6[@]}"
+	} | paste -sd ',' - | sed 's/,/, /g'
+)
+
+rewrite() {
+	awk -v allowed="$ALLOWED_ALL" '
+    BEGIN { peer = 0 }
+    /^\[Interface\]/ { print; next }
+    /^\[Peer\]/      { print; peer = 1; next }
+    /^[[:space:]]*DNS[[:space:]]*=/ { next }
+    /^[[:space:]]*AllowedIPs[[:space:]]*=/ {
+      if (peer) { print "AllowedIPs = " allowed; next }
+    }
+    { print }
+  ' "$SRC"
+}
+
+if [[ $DRY_RUN == 1 ]]; then
+	rewrite | sed -E 's/^(PrivateKey[[:space:]]*=[[:space:]]*).*/\1<redacted>/'
+	exit 0
+fi
+
+[[ $EUID -eq 0 ]] || die "run as root (sudo bash $0)"
+
+install -d -m 700 "$(dirname "$DEST")"
+umask 077
+rewrite >"$DEST"
+chmod 600 "$DEST"
+
+grep -q '^AllowedIPs = 142\.250' "$DEST" || die "rewrite failed: AllowedIPs not narrowed"
+grep -q '2001:4860::/32' "$DEST" || die "rewrite failed: Google IPv6 missing"
+grep -q '^\[Peer\]' "$DEST" || die "rewrite failed: [Peer] lost"
+grep -q '^DNS' "$DEST" && die "rewrite failed: DNS still present"
+grep -q '^Address = .*:.*' "$DEST" || die "rewrite failed: IPv6 inner address lost (Address must keep both families)"
+
+printf 'rendered %s (%d google-v4 + %d google-v6 cidrs, split tunnel)\n' "$DEST" "${#GOOGLE_CIDRS[@]}" "${#GOOGLE_IPV6[@]}"
diff --git a/proton/status.sh b/proton/status.sh
new file mode 100755
index 0000000..dddfa8f
--- /dev/null
+++ b/proton/status.sh
@@ -0,0 +1,39 @@
+#!/usr/bin/env bash
+# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
+# Show the Proton split-tunnel state in one screen.
+#
+#   sudo bash status.sh
+set -uo pipefail
+
+DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
+IFACE=proton
+UNIT="wg-quick@${IFACE}.service"
+
+printf '=== unit ===\n'
+printf 'enabled : %s\n' "$(systemctl is-enabled "$UNIT" 2>/dev/null || echo unknown)"
+printf 'active  : %s\n' "$(systemctl is-active "$UNIT" 2>/dev/null || echo unknown)"
+
+printf '\n=== interface ===\n'
+if [[ $EUID -eq 0 ]]; then
+	if wg show "$IFACE" >/dev/null 2>&1; then
+		wg show "$IFACE" | sed -n '1,14p'
+	else
+		printf 'tunnel %s is not up\n' "$IFACE"
+	fi
+else
+	printf 'run as root for wg stats (sudo bash %s)\n' "$0"
+fi
+
+printf '\n=== default route ===\n'
+ip route show default | head -1
+printf '\n=== google routes ===\n'
+printf 'count : %s\n' "$(ip route 2>/dev/null | grep -c "dev $IFACE")"
+printf '142.250.190.78 -> %s\n' "$(ip route get 142.250.190.78 2>/dev/null | head -1)"
+
+printf '\n=== reachability ===\n'
+for host in generativelanguage.googleapis.com cloudcode-pa.googleapis.com accounts.google.com; do
+	printf '%-38s %s\n' "$host" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "https://$host" || echo fail)"
+done
+
+printf '\n=== config source ===\n'
+printf '%s\n' "$(sed -n 's/^AllowedIPs = //p' /etc/wireguard/proton.conf 2>/dev/null | head -1 | cut -c1-90)..."
diff --git a/proton/systemd/10-split-tunnel.conf.in b/proton/systemd/10-split-tunnel.conf.in
new file mode 100644
index 0000000..76d3e04
--- /dev/null
+++ b/proton/systemd/10-split-tunnel.conf.in
@@ -0,0 +1,9 @@
+[Unit]
+# The split-tunnel config must win over whatever sits in /etc/wireguard:
+# re-render it from the Proton download right before wg-quick reads it.
+# If rendering fails, the unit fails and the tunnel stays down, which keeps
+# SSH reachable instead of replacing the default route with a full tunnel.
+After=network-online.target
+
+[Service]
+ExecStartPre=/bin/bash @DIR@/render-config.sh
diff --git a/proton/up.sh b/proton/up.sh
new file mode 100755
index 0000000..a12e2c5
--- /dev/null
+++ b/proton/up.sh
@@ -0,0 +1,62 @@
+#!/usr/bin/env bash
+# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
+# Bring up the Proton VPN WireGuard tunnel as a Google-only split tunnel.
+#
+#   sudo bash up.sh [/path/to/proton.conf]
+#
+# For boot persistence use the systemd path instead (install-service.sh):
+# this script is the manual switch, the unit is the automatic one.
+#
+# Why a split tunnel: this host is reached over plain SSH (no Tailscale, no
+# console fallback). A Proton full-tunnel config carries AllowedIPs 0.0.0.0/0
+# and replaces the default route, which kills the SSH session the moment the
+# tunnel comes up. render-config.sh narrows AllowedIPs to Google, so ens3 stays
+# the default route and only Google-bound traffic goes through Proton.
+set -euo pipefail
+
+DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
+CONF_SRC="${1:-$DIR/proton.conf}"
+IFACE=proton
+
+die() {
+	printf 'error: %s\n' "$*" >&2
+	exit 1
+}
+
+[[ $EUID -eq 0 ]] || die "run as root (sudo bash $0)"
+command -v wg-quick >/dev/null 2>&1 || die "wireguard-tools missing: sudo apt install -y wireguard-tools"
+
+bash "$DIR/render-config.sh" "$CONF_SRC"
+
+# Idempotent restart: drop a leftover interface from an earlier manual run.
+if wg show "$IFACE" >/dev/null 2>&1; then
+	printf 'tunnel %s already up, restarting\n' "$IFACE"
+	wg-quick down "$IFACE" >/dev/null 2>&1 || true
+fi
+
+wg-quick up "$IFACE"
+sleep 3
+
+printf '\n--- tunnel ---\n'
+wg show "$IFACE" | sed -n '1,14p'
+
+printf '\n--- routing ---\n'
+for ip in 8.8.8.8 142.250.190.78; do
+	printf '%-16s %s\n' "$ip" "$(ip route get "$ip" 2>/dev/null | head -1)"
+done
+printf '%-16s %s\n' "default" "$(ip route show default | head -1)"
+
+printf '\n--- resolved google ips and their route ---\n'
+for host in generativelanguage.googleapis.com cloudcode-pa.googleapis.com www.googleapis.com oauth2.googleapis.com accounts.google.com; do
+	for ip in $(getent ahostsv4 "$host" 2>/dev/null | awk '{print $1}' | sort -u); do
+		dev=$(ip route get "$ip" 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
+		mark="OK"
+		[[ $dev == "$IFACE" ]] || mark="WARN not-tunneled"
+		printf '%-38s %-16s %-6s %s\n' "$host" "$ip" "${dev:-none}" "$mark"
+	done
+done
+
+printf '\n--- reachability ---\n'
+for host in generativelanguage.googleapis.com cloudcode-pa.googleapis.com www.google.com; do
+	printf '%-38s %s\n' "$host" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 12 "https://$host" || echo fail)"
+done
diff --git a/staging/DECISIONS.md b/staging/DECISIONS.md
new file mode 100644
index 0000000..6f349d9
--- /dev/null
+++ b/staging/DECISIONS.md
@@ -0,0 +1,8 @@
+# Architectural Decisions: staging
+
+## [2026-12-09] ADR-001: Initial Slice Baseline
+
+- **Context:** Baseline documentation initialized via governance.
+- **Decision:** Adopting Living Folder Docs standard for this component. Upstream `staging/README.md` (usque project doc) is kept verbatim and never edited.
+- **Consequences:** Local staging notes live here; binary + zips stay gitignored and are fetched via release + `checksums.txt`.
+- **Rollback:** N/A (baseline adoption).
diff --git a/staging/LICENSE.md b/staging/LICENSE.md
new file mode 100644
index 0000000..8e16b38
--- /dev/null
+++ b/staging/LICENSE.md
@@ -0,0 +1,26 @@
+The MIT License (MIT)
+=====================
+
+Copyright © 2025, github.com/Diniboy1123
+
+Permission is hereby granted, free of charge, to any person
+obtaining a copy of this software and associated documentation
+files (the “Software”), to deal in the Software without
+restriction, including without limitation the rights to use,
+copy, modify, merge, publish, distribute, sublicense, and/or sell
+copies of the Software, and to permit persons to whom the
+Software is furnished to do so, subject to the following
+conditions:
+
+The above copyright notice and this permission notice shall be
+included in all copies or substantial portions of the Software.
+
+THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND,
+EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES
+OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
+NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
+HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
+WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
+FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
+OTHER DEALINGS IN THE SOFTWARE.
+
diff --git a/staging/README.md b/staging/README.md
new file mode 100644
index 0000000..f4f4947
--- /dev/null
+++ b/staging/README.md
@@ -0,0 +1,654 @@
+# usque
+
+🥚➡️🍏🍎
+
+Usque is an open-source reimplementation of the Cloudflare WARP client's MASQUE mode. It leverages the [Connect-IP (RFC 9484)](https://datatracker.ietf.org/doc/rfc9484/) protocol and comes with many operation modes including a native tunnel, SOCKS5 and HTTP proxies, and faster TCP-only L4 proxy variants.
+
+## Table of Contents
+
+- [usque](#usque)
+  - [Table of Contents](#table-of-contents)
+  - [Installation](#installation)
+  - [Building from source](#building-from-source)
+    - [Docker](#docker)
+  - [Usage](#usage)
+    - [Registration](#registration)
+    - [Enrolling](#enrolling)
+    - [Native Tunnel Mode (for Advanced Users, Linux and Windows only!)](#native-tunnel-mode-for-advanced-users-linux-and-windows-only)
+      - [On Linux](#on-linux)
+      - [On Windows](#on-windows)
+      - [Routes on Linux](#routes-on-linux)
+      - [Routes on Windows](#routes-on-windows)
+    - [SOCKS5 Proxy Mode (easy, cross-platform)](#socks5-proxy-mode-easy-cross-platform)
+    - [HTTP Proxy Mode (easy, cross-platform)](#http-proxy-mode-easy-cross-platform)
+    - [L4 Proxy Modes (easy, cross-platform)](#l4-proxy-modes-easy-cross-platform)
+    - [Port Forwarding Mode (for Advanced Users, cross-platform)](#port-forwarding-mode-for-advanced-users-cross-platform)
+    - [Connect/Disconnect Hooks](#connectdisconnect-hooks)
+      - [Example on Linux](#example-on-linux)
+      - [Example on Windows](#example-on-windows)
+    - [TCP and HTTP/2 Support](#tcp-and-http2-support)
+      - [HTTP/2 Configuration](#http2-configuration)
+    - [Configuration](#configuration)
+      - [Fields](#fields)
+  - [ZeroTrust support](#zerotrust-support)
+  - [Performance](#performance)
+    - [Performance Tuning](#performance-tuning)
+      - [Linux/BSD](#linuxbsd)
+      - [DNS](#dns)
+  - [Using this tool as a library](#using-this-tool-as-a-library)
+  - [Known Issues](#known-issues)
+  - [Miscellaneous](#miscellaneous)
+    - [Censorship circumvention](#censorship-circumvention)
+  - [Should I replace WireGuard with this?](#should-i-replace-wireguard-with-this)
+    - [Why would you still switch?](#why-would-you-still-switch)
+  - [Protocol \& research details](#protocol--research-details)
+  - [Why was this built?](#why-was-this-built)
+  - [Why did you fork connect-ip-go?](#why-did-you-fork-connect-ip-go)
+  - [Why the name?](#why-the-name)
+  - [Contributing](#contributing)
+  - [Acknowledgements](#acknowledgements)
+  - [Disclaimer](#disclaimer)
+
+## Installation
+
+You can download the latest release from the [releases page](https://github.com/Diniboy1123/usque/releases). For now, Android (`arm64`), Linux (`armv5`, `armv6`, `armv7`, `arm64`, `amd64`), Windows (`arm64`, `amd64`, `386`) and Darwin (`arm64`, `amd64`) binaries are provided. **However only the Linux `amd64` binary was tested.** If you have a different platform, you can build from source.
+
+Extract the archive and you will find a binary named `usque` in the root directory. You can move this binary to a directory in your `PATH` to make it accessible from anywhere.
+
+## Building from source
+
+Since the tool is written in Go, it should be rather trivial.
+
+1. Ensure that you have Go installed on your system. You can download it from [here](https://golang.org/dl/). At least Go 1.26.3 is required.
+2. Clone this repository and switch to the project's root directory
+3. Build the project using the following command:
+```shell
+CGO_ENABLED=0 go build -ldflags="-s -w" .
+```
+
+And that will produce an `usque` binary in the current directory.
+
+If you would rather cross compile, set the `GOOS` and `GOARCH` environment variables accordingly. For example, to build for Windows on a Linux system:
+```shell
+GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -ldflags="-s -w" .
+```
+
+### Docker
+
+You can deploy the tool using Docker. [Dockerfile](Dockerfile) is provided in the repository. To build the image, run:
+
+```shell
+docker build -t usque:latest .
+```
+
+Example usage *(spawns a SOCKS proxy and exposes it on port 1080)*:
+
+```shell
+docker run -it --rm -p 1080:1080 usque:latest socks
+```
+
+## Usage
+
+```shell
+$ ./usque --help
+An unofficial Cloudflare Warp CLI that uses the MASQUE protocol and exposes the tunnel as various different services.
+
+Usage:
+  usque [command]
+
+Available Commands:
+  completion    Generate the autocompletion script for the specified shell
+  enroll        Enrolls a MASQUE private key and switches mode
+  help          Help about any command
+  http-proxy    Expose Warp as an HTTP proxy with CONNECT support
+  l4-http-proxy Expose Warp as an L4 TCP-only HTTP proxy with CONNECT support
+  l4-socks      Expose Warp as an L4 TCP-only SOCKS5 proxy
+  nativetun     Expose Warp as a native TUN device
+  portfw        Forward ports through a MASQUE tunnel
+  register      Register a new client and enroll a device key
+  socks         Expose Warp as a SOCKS5 proxy
+  version       Print the version number of usque
+
+Flags:
+  -c, --config string   config file (default is config.json) (default "config.json")
+  -h, --help            help for usque
+
+Use "usque [command] --help" for more information about a command.
+```
+
+Before doing anything, you need to *register*.
+
+### Registration
+
+There is a handy *(though not too feature-rich)* `register` subcommand that creates a fresh Warp account ready to use. It also takes care of device registration and MASQUE device enrollment. Call this once and it will create a working configuration for future use in modules.
+
+A simple example would be:
+
+```shell
+$ ./usque register
+```
+
+> [!TIP]
+> If you want to specify a name for the device, you may do so by specifying `-n <device-name>`.
+
+> [!TIP]
+> If you want to register with ZeroTrust, you need to obtain the team token and do so by specifying `--jwt <team-token>`.
+> 1. Visit `https://<team-domain>/warp` and complete the authentication process.
+> 2. Obtain the team token from the success page's source code, or execute the following command in the browser console: `console.log(document.querySelector("meta[http-equiv='refresh']").content.split("=")[2])`.
+
+If you didn't get rate-limited or any other error, you should see a `Successful registration` message and a working config. In case of certain issues such as rate limiting, you may need to wait a bit and try again.
+
+### Enrolling
+
+While the registration command also handles device enrollment, in some cases, you may want to re-enroll the old key found in the config. This is useful when migrating from one device to another while the server still has the old client key enrolled. Or if your account had WireGuard enabled and you want to switch to MASQUE.
+
+> [!NOTE]
+> This command refreshes your config with data downloaded from Cloudflare servers, so make sure you have backups.
+
+> [!TIP]
+> When using ZeroTrust this command can update the config with the newly assigned IPv4 and IPv6 addresses. This is useful, because IPv6 doesn't seem to work there if the IPv6 in config isn't up to date. Personal WARP doesn't seem to be affected by this.
+
+```shell
+$ ./usque enroll
+```
+
+### Native Tunnel Mode (for Advanced Users, Linux and Windows only!)
+
+The native tunnel is a good choice when you want a real network interface. It is also one of the faster modes of operation.
+
+#### On Linux
+
+It **requires the `TUN` device** to be available on the system. This means your kernel must support loading the `tun.ko` module. **`iproute2` is also a requirement**. While it is still userspace, traffic is directly injected into the kernel's network stack, therefore you will see a real network interface and you will be able to tunnel any IP (Layer 3) traffic that WARP supports. Since it creates a real network interface and also attempts to set IP addresses, **it will most likely require root privileges**.
+
+#### On Windows
+
+It requires the [wintun.dll](https://www.wintun.net/) file to be present in the same directory as the `usque.exe` binary. Then it will take care of bringing up the interface and setting the IP addresses. Normally this also requires administrative privileges.
+
+To bring up a native tunnel, execute:
+
+```shell
+$ sudo ./usque nativetun
+```
+
+Unless otherwise specified, you should see a `tun0` (or `tun1`, `tun2`, etc.) interface appear on Linux. On Windows, the interface is typically named `usque`. If you didn't disable IPv4 and IPv6 inside the tunnel using cli flags (on Linux), you should also see the IPv4 and IPv6 address pre-assigned to this interface. This should be enough for applications that can route traffic through a specific network interface to function. For example `ping`:
+
+```shell
+$ ping -I tun0 1.1
+```
+
+Or `curl`:
+
+```shell
+$ curl --interface tun0 https://cloudflare.com/cdn-cgi/trace
+```
+
+Should just work. However **the tool doesn't set any routes**. If you need that, you have to do that manually. For example, to route all traffic to the tunnel, you need to make sure that the address used for tunnel communication is routed to your regular network interface. For that, open the `config.json` and check the endpoint address. If you plan to connect to the Cloudflare endpoint using IPv4, you will most likely see this:
+
+```json
+"endpoint_v4": "162.159.198.1"
+```
+
+Remember that for the next steps.
+
+#### Routes on Linux
+
+Assuming your regular network interface is `eth0` and your gateway address is `192.168.1.1`, you can add a route like this:
+
+```shell
+$ sudo ip route add 162.159.198.1/32 via 192.168.1.1 dev eth0
+```
+
+After that, you can add a default route to the `tun0` interface for both IPv4 and IPv6:
+
+```shell
+$ sudo ip route add default dev tun0 && sudo ip -6 route add default dev tun0
+```
+
+#### Routes on Windows
+
+First, determine the interface index for your regular network adapter by running:
+
+```cmd
+route print
+```
+
+Look under the **Interface List** for the correct index number.
+
+Before adding default routes, determine the gateway for your tunnel interface by running:
+
+```cmd
+ipconfig
+```
+
+Look for the adapter named `usque` (or whatever name you have for your tunnel interface) and note its gateway address.
+
+Assuming:
+
+* Tunnel endpoint: `162.159.198.1`
+* Gateway: `192.168.1.1`
+* Interface index: `12`
+* Tunnel interface: `usque` (replace with the actual name or index of your tunnel interface)
+
+Run the following commands in an **elevated Command Prompt** (Run as Administrator):
+
+```cmd
+route add 162.159.198.1 mask 255.255.255.255 192.168.1.1 metric 1 if 12
+```
+
+Then add default routes to route all traffic through the tunnel:
+
+```cmd
+route add 0.0.0.0 mask 0.0.0.0 [TUNNEL_GATEWAY] metric 1 if [TUN_INTERFACE_INDEX]
+route add ::/0 [TUNNEL_GATEWAY] metric 1 if [TUN_INTERFACE_INDEX]
+```
+
+> [!NOTE]
+> Replace `[TUNNEL_GATEWAY]` and `[TUN_INTERFACE_INDEX]` with the actual values for your tunnel adapter. You can get these by checking `ipconfig` and `route print`.
+
+> [!CAUTION]
+> Always be careful with default routes, especially if you are running this on a headless machine. It is very easy to close yourself out of your current session. I suggest [network namespaces](https://man7.org/linux/man-pages/man7/network_namespaces.7.html) on Linux as a safer playground for experiments or a spare VM with physical access or serial console.
+> On Windows, you can set specific routes first such as `8.8.8.8/32` to ensure the tunnel works before adding a default route.
+
+### SOCKS5 Proxy Mode (easy, cross-platform)
+
+> [!TIP]
+> If you are OK with using QUIC (UDP) to connect to WARP and don't need UDP support for your SOCKS proxy, [L4 mode](#l4-proxy-modes-easy-cross-platform) is more efficient.
+
+If you just want to expose the tunnel as a quickly deployable proxy and your client supports SOCKS5, this mode is for you. It **supports both IPv4 and IPv6**. **TCP and UDP** even! It is also **cross-platform** and doesn't require any special kernel modules or root privileges. However it emulates an entire user-space network stack, so it can be resource hungry.
+
+To start a SOCKS5 proxy, you can run:
+
+```shell
+$ ./usque socks
+```
+
+By default this will launch a SOCKS5 proxy on `0.0.0.0:1080` **with no authentication**. You can choose to bind to a specific address and port by specifying `-b` and `-p` respectively. You can also enable authentication by specifying `-u` and `-w` for username and password. For example:
+
+```shell
+$ ./usque socks -b 127.0.0.1 -p 8080 -u myuser -w mypass
+```
+
+Will start a SOCKS5 proxy accessible only on `127.0.0.1:8080` with username `myuser` and password `mypass`.
+
+Test the proxy with `curl`:
+
+```shell
+curl -x socks5://myuser:mypass@localhost:8080 https://cloudflare.com/cdn-cgi/trace
+```
+
+> [!NOTE]
+> Since the proxy emulates its own networking stack, it's generally safe to say that users won't be able to access internal IPs and services the host has access to using the proxy. However the internal WARP network is available for them unfiltered. If you have ZeroTrust and Gateway on, users of your proxy may be able to reach each other as no manual filtering is applied. **Inside the tunnel they will be able to connect to any TCP or UDP service**.
+
+> [!CAUTION]
+> Local SOCKS5 **traffic is not encrypted** since SOCKS5 does not support encryption. You probably shouldn't transport statewide secrets from one device to another on a public WiFi that has `usque` running.
+
+> [!NOTE]
+> For now only one `user:pass` is supported.
+
+### HTTP Proxy Mode (easy, cross-platform)
+
+> [!TIP]
+> If you are OK with using QUIC (UDP) to connect to WARP, [L4 mode](#l4-proxy-modes-easy-cross-platform) is more efficient.
+
+Another easy to "*get up and running*" mode of operation is the HTTP proxy mode. **Almost all clients support HTTP proxies**. Regular HTTP unencrypted traffic sent to this proxy will simply be forwarded to the WARP network. For HTTPS and any other **TCP traffic**, the proxy exposes a HTTP `CONNECT` method. This mode is **cross-platform** and doesn't require any special kernel modules or root privileges. However it emulates an entire user-space network stack, so it can be resource hungry.
+
+To start a HTTP proxy, you can run:
+
+```shell
+$ ./usque http-proxy
+```
+
+By default this will launch a HTTP proxy on `0.0.0.0:8000` **with no authentication**. You can choose to bind to a specific address and port by specifying `-b` and `-p` respectively. You can also enable authentication by specifying `-u` and `-w` for username and password. For example:
+
+```shell
+$ ./usque http-proxy -b 127.0.0.1 -p 8080 -u myuser -w mypass
+```
+
+Will start a HTTP proxy accessible only on `127.0.0.1:8080` with username `myuser` and password `mypass`.
+
+Test the proxy with `curl`:
+
+```shell
+curl -x http://myuser:mypass@localhost:8080 https://cloudflare.com/cdn-cgi/trace
+```
+
+> [!NOTE]
+> Since the proxy emulates its own networking stack, it's generally safe to say that users won't be able to access internal IPs and services the host has access to using the proxy. However the internal WARP network is available for them unfiltered. If you have ZeroTrust and Gateway on, users of your proxy may be able to reach each other as no manual filtering is applied. **Inside the tunnel they will be able to connect to any TCP service.**
+
+> [!CAUTION]
+> Local HTTP **traffic is not encrypted** since HTTP does not support encryption, and HTTPS isn't implemented. It should be trivial to add, but I didn't need it yet. You probably shouldn't transport statewide secrets from one device to another on a public WiFi that has `usque` running.
+
+> [!NOTE]
+> For now only one `user:pass` is supported.
+
+### L4 Proxy Modes (easy, cross-platform)
+
+If your clients are fine with TCP only proxying, the L4 modes are the lighter option. They use direct HTTP/3 CONNECT streams, skip UDP/datagram handling, and avoid the extra user-space networking stack that the full SOCKS5 and HTTP proxy modes need. They are cross-platform and do not require elevated privileges.
+
+Use `l4-http-proxy` when you want an HTTP proxy with CONNECT support, or `l4-socks` when you want SOCKS5 compatibility:
+
+```shell
+$ ./usque l4-http-proxy
+```
+
+```shell
+$ ./usque l4-socks
+```
+
+They support the same bind, port, auth, DNS, and hook flags as the other proxy modes. **For TCP-only workloads, these modes should generally outperform the full proxy stack.**
+
+More details [in the wiki](https://github.com/Diniboy1123/usque/wiki/L4-proxy-mode).
+
+### Port Forwarding Mode (for Advanced Users, cross-platform)
+
+While most other modes expose the tunnel in some way or another, this mode is intended for more advanced use-cases. Think of it a bit like SSH forwarding. It allows you to either forward a specific port from the host to the WARP network or from the WARP network to the host.
+
+*Why would you do that, you may ask?* For regular WARP, this feature is pretty useless. In fact the tool's `registration` command cannot even set this up properly. However with some manual configuration and assuming you have a ZeroTrust network, you can configure WARP to WARP device communication. Each device will have a unique internal IPv4 and IPv6 address and they can reach each other that way. This is not how it works out of the box however, so [follow the offical guide](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/private-net/warp-to-warp/) to set it up. Once you have it working, you can use this feature to forward ports to and from the WARP network.
+
+> [!TIP]
+> It is very important for this mode to function properly to have up to date IP addresses in the config. Running the [enrollment](#enrolling) process before bringing up the forwarding should set the correct IPs.
+
+This mode is **cross-platform** and doesn't require any special kernel modules or root privileges. However it emulates an entire user-space network stack, so it can be resource hungry.
+
+As for the setup. Let's say you have this in the config:
+
+```json
+"ipv4": "100.96.0.3"
+```
+
+Which means that your device's internal IPv4 address is `100.96.0.3`. You are running a webserver on the host machine on port `8080`. Then there is another device with internal IPv4 address `100.96.0.2` that also exposes a webserver on port `8081`. You would like to forward the host's port `8080` to the WARP network and the WARP network's port `8081` to the host. To set this up, you can run:
+
+```shell
+$ ./usque portfw -R 100.96.0.3:8080:localhost:8080 -L localhost:8081:100.96.0.2:8081
+```
+
+> [!TIP]
+> The syntax isn't exactly like the one from SSH. I suggest that you specify the syntax as seen in the example preferably with IP addresses and not hosts.
+
+> [!TIP]
+> Any number of ports are supported. You can chain many ports together if you specify the flag and the corresponding argument one after another.
+
+### Connect/Disconnect Hooks
+
+All tunnel modes can invoke an external executable after each successful tunnel connect and after each tunnel loss. This is useful for re-applying routes, firewall rules, or notifications without hard-coding them into the tool.
+
+- `--on-connect <path>`: executed after every successful connect (including reconnects).
+- `--on-disconnect <path>`: executed after every tunnel loss.
+
+Both flags take a path to a single executable. The path is **exececuted directly**, so no shell is spawned, and no arguments are passed. If you need a one-liner like `ip route add ...`, wrap it in a small shell script.
+
+Hooks run **fire-and-forget** in the background, so a hung hook cannot stall the tunnel. Their stdout and stderr are captured line-by-line and forwarded to the standard log with a `hook[connect]` / `hook[disconnect]` prefix.
+
+The hook subprocess inherits the parent environment (so `PATH`, `HOME`, etc. work normally) plus the following `USQUE_*` variables:
+
+- `USQUE_EVENT`: `connect` or `disconnect`.
+- `USQUE_MODE`: `nativetun`, `socks`, `http-proxy`, `l4-socks`, `l4-http-proxy`, or `portfw`.
+- `USQUE_IFACE`: tun interface name (only set in `nativetun` mode).
+- `USQUE_IPV4`: internal IPv4 from the config.
+- `USQUE_IPV6`: internal IPv6 from the config.
+- `USQUE_ENDPOINT`: MASQUE endpoint address the tunnel is using.
+
+#### Example on Linux
+
+```shell
+$ sudo ./usque nativetun \
+    --on-connect /etc/usque/up.sh \
+    --on-disconnect /etc/usque/down.sh
+```
+
+```shell
+# /etc/usque/up.sh
+#!/bin/sh
+set -e
+ip route replace 162.159.198.1/32 via 192.168.1.1 dev eth0
+ip route del default || true
+ip route replace default dev "$USQUE_IFACE"
+ip -6 route replace default dev "$USQUE_IFACE"
+echo "nameserver 1.1.1.1" > /etc/resolv.conf
+```
+
+#### Example on Windows
+
+On Windows you can point `--on-connect` / `--on-disconnect` at a `.bat`, `.cmd`, or `.exe`. Env vars are accessed as `%USQUE_IFACE%`, `%USQUE_IPV4%`, etc. Run `usque` in an elevated Command Prompt so the hook inherits the privileges needed to modify routes.
+
+```cmd
+> usque.exe nativetun ^
+    --on-connect C:\usque\up.bat ^
+    --on-disconnect C:\usque\down.bat
+```
+
+```bat
+@rem C:\usque\up.bat
+@echo off
+netsh interface ipv4 delete route 0.0.0.0/0 "%USQUE_IFACE%" >nul 2>&1
+netsh interface ipv4 add route    0.0.0.0/0 "%USQUE_IFACE%" 0.0.0.0
+netsh interface ipv6 delete route ::/0      "%USQUE_IFACE%" >nul 2>&1
+netsh interface ipv6 add route    ::/0      "%USQUE_IFACE%" ::
+```
+
+If you prefer PowerShell, keep the hook itself pointed at a small `.bat` stub that invokes `powershell.exe -NoProfile -ExecutionPolicy Bypass -File up.ps1`. the hook runner does not accept extra arguments, so AFAIK a wrapper is the simplest way to reach a `.ps1`.
+
+> [!TIP]
+> Because `on-connect` fires on every reconnect, write your scripts to be idempotent. Prefer `ip route replace` / `netsh ... delete` + `add` over plain `add`, check-before-add for firewall rules, and so on.
+
+> [!NOTE]
+> Hooks are not run on initial process startup before the first connect, nor on final process shutdown. They fire strictly in response to tunnel lifecycle events.
+
+### TCP and HTTP/2 Support
+
+While `usque` was originally designed with a focus on **QUIC** and **HTTP/3**, Cloudflare has since introduced TCP fallback support in their official clients. `usque` now supports this connection method via `--http2`.
+
+For full details and troubleshooting, see the wiki page: [HTTP/2 support](https://github.com/Diniboy1123/usque/wiki/HTTP-2-support).
+
+#### HTTP/2 Configuration
+
+To connect via TCP/HTTP/2, use the `--http2` CLI flag.
+
+Because endpoints cannot be reliably pulled from the API, you can manage HTTP/2 connections with:
+
+- `endpoint_h2_v4`: IPv4 address for HTTP/2 mode.
+- `endpoint_h2_v6`: IPv6 address for HTTP/2 mode.
+
+Default behavior:
+
+- If `endpoint_h2_v4` is not set, `usque` uses `162.159.198.2`.
+- `endpoint_h2_v6` is intentionally empty by default and must be configured manually when you want HTTP/2 over IPv6.
+
+### Configuration
+
+For simplicity, the tool uses a JSON configuration file. The default file is `config.json` in the current directory. You can specify a different file using the `-c` flag. This will be respected by all subcommands. Without a configuration file only the `register` subcommand will work.
+
+Example config:
+
+```json
+{
+  "private_key": "M...redacted...==",
+  "endpoint_v4": "162.159.198.1",
+  "endpoint_v6": "2606:4700:103::",
+  "endpoint_h2_v4": "162.159.198.2",
+  "endpoint_h2_v6": "",
+  "endpoint_pub_key": "-----BEGIN PUBLIC KEY-----\nMFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEIaU7MToJm9NKp8YfGxR6r+/h4mcG\n7SxI8tsW8OR1A5tv/zCzVbCRRh2t87/kxnP6lAy0lkr7qYwu+ox+k3dr6w==\n-----END PUBLIC KEY-----\n",
+  "license": "A...redacted...Z",
+  "id": "00000000-0000-0000-0000-000000000000",
+  "access_token": "00000000-0000-0000-0000-000000000000",
+  "ipv4": "172.16.0.2",
+  "ipv6": "2606:redacted:1"
+}
+```
+
+#### Fields
+
+- `private_key`: Base64 encoded ECDSA private key on the NIST P-256 curve in ASN.1 DER format. **Confidential.** This is used for device authentication.
+- `endpoint_v4`: IPv4 address of the Cloudflare WARP endpoint. **Public.** Used for connecting to the WARP network.
+- `endpoint_v6`: IPv6 address of the Cloudflare WARP endpoint. **Public.** Used for connecting to the WARP network.
+- `endpoint_h2_v4`: IPv4 address used by `--http2`. Defaults to `162.159.198.2` when empty. **Public.**
+- `endpoint_h2_v6`: IPv6 address used by `--http2`. Empty by default and must be set manually for HTTP/2 over IPv6. **Public.**
+- `endpoint_pub_key`: Base64 encoded ECDSA public key on the NIST P-256 curve in PEM format. **Public.** This is used to ensure that we are indeed talking to the Cloudflare WARP endpoint and not being [MiTM](https://en.wikipedia.org/wiki/Man-in-the-middle_attack)'d.
+- `license`: License returned by the server for our account. **Confidential.** With this, you can pair multiple devices to the same account.
+- `id`: Device ID given by the server to us. **Public.** This is used for device identification and API calls.
+- `access_token`: Access token given by the server to us upon registration/login. **Confidential.** This is used for API calls.
+- `ipv4`: Internal IPv4 address assigned to the device by the Cloudflare WARP network. **Public.** This is assigned to the device's interface and is also used for communication between devices in the [port forwarding mode](#port-forwarding-mode-for-advanced-users-cross-platform).
+- `ipv6`: Internal IPv6 address assigned to the device by the Cloudflare WARP network. **Public.** This is assigned to the device's interface and is also used for communication between devices in the [port forwarding mode](#port-forwarding-mode-for-advanced-users-cross-platform).
+
+## ZeroTrust support
+
+In my view ZeroTrust is Cloudflare's enterprise version of WARP. Explaining this in depth would be beyond the scope of this README.
+
+While the tool won't be able to log you in to ZeroTrust *(as SSO is required for login there)* practice shows that you can get connection working if you really want to. For that you need to run `./usque register --jwt <jwt>` or put together a config file manually. If you choose to put together a config file manually, I suggest using the `register` command to obtain a personal WARP config. Keep all fields unchanged except for `access_token` and `id`. As for how to obtain these, be creative. For example both of these can be carved out from `/var/lib/cloudflare-warp/reg.json` if using the official WARP client on Linux. Or existing device IDs are listed in the ZeroTrust dashboard. Once these are in place, you can use the `enroll` command to refresh the config with the new data. You will see that the `license` field is empty. This is normal. ZeroTrust doesn't use licenses *(to my knowledge)*.
+
+Warp to warp communication is supported by all modes of this tool if you have it [correctly set up](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/private-net/warp-to-warp/). Proxies and tunnels can reach services exposed on other devices and [port forwarding](#port-forwarding-mode-for-advanced-users-cross-platform) can be used to forward ports to and from the WARP network.
+
+> [!TIP]
+> These tunnels seem to access the better-routed `warp=plus` network. However, once Proxy is enabled—which is required for Warp-to-Warp communication—the connection is downgraded to `warp=on`. This results in degraded *(athough usually still quite generous)* performance.
+
+> [!TIP]
+> By default Cloudflare logs most requests. You might want to turn that off to preserve the uncertain belief of a little more privacy. 👀
+
+> [!WARNING]
+> **You must reconnect after making changes for them to take effect.**
+
+> [!NOTE]
+> **You should probably set SNI to `zt-masque.cloudflareclient.com`** by specifying `-s zt-masque.cloudflareclient.com` when using any mode that involves tunnel connection. The default `consumer-masque.cloudflareclient.com` also works, but discouraged.
+
+## Performance
+
+The project is still in early stages of development *(I am happy I even got it working)* and performance wasn't a priority. In fact I am not even too familiar with Go. The official client *(at least on Linux and Android)* is implemented in Rust with the awesome [quiche](https://github.com/cloudflare/quiche) project. In contrast, this tool is written in Go and leverages the well-maintained [quic-go](https://github.com/quic-go/quic-go) library, which offers broad support for the QUIC protocol. However it only supports `reno` congestion control and it isn't the most performant implementation out there especially for high latency network environments.
+
+Many other features such as [happy eyeballs](https://en.wikipedia.org/wiki/Happy_Eyeballs) are also missing.
+
+So yes, the performance might not be the best. However, I was able to squeeze out `833.60 Mbps` download and `772.88 Mbps` upload on a 1 Gbps connection with Warp+ upon the first try using the SOCKS5 proxy mode with Firefox and [speedtest.net](https://www.speedtest.net/). The test was conducted on an `AMD Ryzen 7 5700U` config with `16 GB` of RAM on `Arch Linux`. That is good enough for me. I am sure there is room for improvement. But keep in mind that this is all userspace; SOCKS mode even emulates its own network stack. CPU usage was around 26%.
+
+I heard that Windows performance is worse. I don't have a Windows machine to test it on. If you do, please let me know about your experience.
+
+### Performance Tuning
+
+#### Linux/BSD
+
+`quic-go` will nicely warn you if this is set to a too small value on your machine. But the default UDP buffer size on Linux is quite small. You can increase it by running:
+
+```shell
+$ sudo sysctl -w net.core.rmem_max=7500000
+$ sudo sysctl -w net.core.wmem_max=7500000
+```
+
+Refer to the [quic-go documentation](https://github.com/quic-go/quic-go/wiki/UDP-Buffer-Sizes) for a better explanation.
+
+#### DNS
+
+By default all modes except for the native tunnel mode will use [Quad9](https://quad9.net/) to resolve DNS traffic. While this seems to be an odd choice for a Cloudflare client, I prefer them over `1.1.1.1` because of their privacy claims. I believe it's a decent default. However `1.1.1.1` has better performance usually. You are free to change the DNS server used by the tool by specifying the `-d` flag.
+
+For example:
+
+```shell
+$ ./usque socks -d 1.1.1.1 -d 1.0.0.1 -d 2606:4700:4700::1111 -d 2606:4700:4700::1001
+```
+
+Native tunnels will not customize DNS. Whatever you have set on your system will be preferred. Routing of DNS packets to the tunnel or somewhere else is also entirely up to you.
+
+## Using this tool as a library
+
+This is primarily a CLI tool for now. However some efforts were made to document and expose certain functions that can be used to build your own applications. **I do not recommend this** as of now though, because the implementation is quite unstable and the API is subject to change. I also didn't do the best job at abstraction, because my primary goal was to get it working and the second goal was to make something easily readable. So instead of using it directly as a library, people can fork and plug in extra functionality as they wish. I am open to PRs that make the code more modular and easier to use as a library.
+
+As a starting point, you can reach out to the [`api/`](api/) package. For examples, take a look at the [`cmd/`](cmd/) package.
+
+## Known Issues
+
+- **remote end disconnects**: If you are inactive for a while, the remote end might disconnect you with a `H3_NO_ERROR` error. Similar behavior was observed earlier on their well studied `WireGuard` implementation where too long open connections with not significant network activity were disconnected. The official apps just reconnect once that happens, therefore I implemented a similar behavior. Therefore if you see disconnects, don't worry, it's probably just the remote end. The tool will reconnect automatically once you generate some outgoing traffic.
+- **interaction with the Cloudflare API is limited**: This one is also intended. The tool's primary focus is MASQUE. If you want better support, I suggest the official client or [wgcf](https://github.com/ViRb3/wgcf).
+- **no support for WireGuard**: This is a MASQUE client. If you want WireGuard, use the official client or [wgcf](https://github.com/ViRb3/wgcf).
+- **no support for DoH etc.**: Yeah, the official clients expose a lot of extra DNS related features. I wanted to keep this lightweight. Those will probably not be supported by me. If you want, you are free to use 3rd party DoH clients and configure them to use the tunnel interface. DNS over Warp should already be working on all modes except for the native tunnel mode as all DNS queries made inside the tunnel will go through the tunnel (unless you use the `-l` flag).
+- **slow initial speeds**: You may experience slow speeds when opening a new connection that can gradually increase by time. This is due to the `reno` congestion control algorithm used by `quic-go`. It is not the most performant one out there, especially not for high latency environments. We have to wait for support for different congestion control algorithms and see how they compare. For instance there is an open issue for [BBR](https://github.com/quic-go/quic-go/issues/4565).
+- **native tunnels only support Linux**: This is due to the fact that we depend on the `TUN` device. While that exists on Android, without root it's hard to use in its current form. Windows support would be feasible, but I don't have experience with the Windows APIs regarding how to assign IP addresses to network interfaces. BSD and macOS support is uncertain. All these platforms are unsupported for now, because I don't have the means to test them and I am not willing to share untested code. PRs are welcome.
+
+## Miscellaneous
+
+### Censorship circumvention
+
+There is hardly a way to distinguish MASQUE traffic from other HTTP/3 traffic. However QUIC mandates TLS v1.3 so we send a ClientHello with `client-masque.cloudflareclient.com` in the SNI field. Some firewalls may block this. You can change the SNI by specifying `-s` flag to any domain *(based on my experience)* and the connection will still work. Please note that this is definitely not Cloudflare's intended use case *(just a nice side effect)*. And before doing any circumvention attempts, you should make sure you are not breaking any laws. Personally I only see this as a clear benefit for masking the fact that we are connecting to Warp from MiTMers.
+
+## Should I replace WireGuard with this?
+
+That depends on your needs. 😊 WireGuard is a great protocol and its modern/fast cryptography plus the ability to have kernel mode support are both great things. If it works for you, I don't believe you should switch.
+
+MASQUE is userspace, and so is QUIC, the underlying protocol, making the implementation slower. While it also has certain benefits such as full blown TLS support *(WireGuard comes with a fixed set of ciphers)*, adjustable congestion control, more advanced tuning parameters, it is also more complex.
+
+At the end of the day, if you are happy with WireGuard, I don't see a reason to switch. If you are happy with Warp, but you want to use it on a platform that doesn't have official support, this tool might be for you.
+
+### Why would you still switch?
+
+- **reports that WARP+ doesn't work anymore over WireGuard arose lately**: I saw reports that WARP+ doesn't work anymore over WireGuard. While I cannot confirm this, I read reports that it is the case for some, ([see](https://github.com/ViRb3/wgcf/issues/459#issuecomment-2645319671)). It seems to work for me with this tool, so I consider this a feasible alternative.
+- **you want to use WARP on a platform that doesn't have official support**: This tool is cross-platform and open-source, so you are free to use it on any platform that supports Go. This includes Windows, macOS, BSD, Linux, Android, iOS, etc. I hope it will work on all of them.
+- **certain networks block WireGuard**: Certain networks block WireGuard, but don't block QUIC.
+- **you are the curious type**: You are the curious type and you want to experiment with cool new technologies. MASQUE is a new and interesting approach... So why not? 😊
+
+## Protocol & research details
+
+This document would be large and too horrific for the average reader if I included all the details about the protocol and the research I did. If you are one of the few people who would be interested in some details, please refer to the [RESEARCH.md](RESEARCH.md) file. That one summarizes the research I did and the protocol details I found in a blog post like format. In the future I plan to write a clear and concise protocol document as well that will be linked here. Currently only the HTTP/3 is included there.
+
+## Why was this built?
+
+Mostly because I wanted to experiment with cool new technology, and MASQUE caught my attention. I was shocked to see that there are not many open-source implementations out there, in fact I haven't really seen any practical uses for `connect-ip` open-sourced yet. I wanted to change that and *"advertise"* a bit.
+
+Secondly, I rely on WARP quite frequently for Cloudflare proxied websites as peering between my ISP and regular Cloudflare protected websites is not the best. With WARP+, I get better routes and faster speeds. However, the official client's WireGuard implementation runs in userspace, so I was using `wgcf` instead to run it in kernel mode. It has been misbehaving a lot lately; for some reason, I have to reconnect multiple times whenever I want to use it. It started working after a few tries, but it was annoying. There are a few issues open on the `wgcf` repository that are related to this, like [this](https://github.com/ViRb3/wgcf/issues/158) and [this](https://github.com/ViRb3/wgcf/issues/50). WireGuard was also blocked on the local train WiFi, but MASQUE wasn't.
+
+Then I switched to the official client and MASQUE which worked much more reliably. However the whole app is quite heavy ([260 MiB compressed for Android](https://play.google.com/store/apps/details?id=com.cloudflare.onedotonedotonedotone) by the time I am writing this). *Cloudflare One, the enterprise version is much lighter...*
+
+But anyway, I found that the app used too much memory and that wasn't even the worst part.
+
+I figured this while casually sitting on a train, browsing the interwebz with Warp on. Once in a while it would crash and disconnect the entire VPN profile leaving my traffic exposed to the local WiFi. That was quite unpleasant and the final straw that made me start this project.
+
+While it doesn't exactly solve the reconnect issue yet either, it is planned. And with the leap forward to open-sourcing this, I hope that the community can help me make this tool better and more reliable.
+
+## Why did you fork connect-ip-go?
+
+Because Cloudflare's implementation isn't exactly RFC 9484 compliant and it's not going to work without directly monkey patching the library. Find my ugly, but hopefully working version [here](https://github.com/Diniboy1123/connect-ip-go).
+
+## Why the name?
+
+Obviously I didn't plan to name it `warp`, `cloudflare` or anything similar to reduce conflicts or to make users knock on the wrong doors for support because of my faulty implementation attempts.
+
+Since the underlying technology is MASQUE, I wanted to come up with something short, memorable and unique, but still related to the underlying technology. I had a fun 4 years of Latin in school, so I figured the perfect name would be `usque`. If I can trust my rusty memory, it means `all the way`. I thought it was a good fit, because it is a tool that tunnels all the way to the Cloudflare network. We also go a long way until this becomes stable. You get the idea... 😊  It is also (hopefully) unique enough to not conflict with other projects.
+
+## Contributing
+
+Contributions are welcome. In fact I am a university student with very limited time and resources. For now the tool mostly implements my needs and ideas, but I would like to see it grow and become more stable with many exciting features to come. If you have any ideas, suggestions, bug reports or even code contributions, feel free to open an issue or a pull request. I will do my best to get back to you.
+
+## Acknowledgements
+
+This tool wouldn't exist without the following incredible projects. Please go and star them all if you like this project!
+
+- [Cloudflare Blogs](https://blog.cloudflare.com/) - They have some interesting insights documented across their blogs. I learned some bits and pieces from there.
+- [cobra](github.com/spf13/cobra) - Powerful CLI library for Go. Used for the CLI interface. Absolutely love it.
+- [connect-ip-go](https://github.com/quic-go/connect-ip-go) - ~~The only open-source implementation for `RFC 9484` I could find.~~ (this is not true anymore, [see](RESEARCH.md#interesting-other-connect-ip-related-projects)) Our entire IP tunneling depends on this. We rely on my fork of this project heavily.
+- [Frida](https://frida.re/) - This was a huge help for dynamic analysis of the official client. I was able to see what was going on in the app in real time and dumping certain values.
+- [frida-interception-and-unpinning](https://github.com/httptoolkit/frida-interception-and-unpinning/tree/4d477da) - Very good at unpinning cert. pinning, so I could explore how API calls were made by the app.
+- [friTap](https://github.com/fkie-cad/friTap) - For being an exceptionally well written and easy to use Frida script that one can use to dump TLS secrets effortlessly.
+- [Go](https://go.dev/) - The Go programming language. I am not a professional developer, but I was able to get this working with Go. It is a great language.
+- [go-socks5](github.com/things-go/go-socks5) - A great SOCKS5 library for Go. Used for the SOCKS5 proxy mode. Taught me a lot about the SOCKS protocol.
+- [gvisor](https://gvisor.dev/) - Gvisor is a great tool for running untrusted code in a safe environment. They also implement a complete network stack in userspace. This makes it possible for all proxy modes to run without root and cross-platform.
+- [IDA Free](https://hex-rays.com/ida-free) - Great stuff for dealing with rust binaries. Helped a lot with understanding the official client.
+- [JADX-GUI](https://github.com/skylot/jadx) - Great stuff for dealing with Android APKs. Helped a lot with understanding the official client.
+- [masque-go](https://github.com/quic-go/masque-go) - While I didn't end up using it, as this is for `connect-udp` like `RFC 9298` compliant MASQUE servers, it was a great starting point while I was researching the topic.
+- [mitmproxy](https://mitmproxy.org/) - Very useful for intercepting API calls made by the official client.
+- [netlink](github.com/vishvananda/netlink) - A great library for interacting with the Linux network stack using `iproute2`. Used for the native tunnel mode on Linux.
+- [quic-go](https://github.com/quic-go/quic-go) - Powerful QUIC library for Go, used for many things from establishing the connection to maintaining it.
+- [uritemplate](github.com/yosida95/uritemplate) - A great library for parsing URI templates. Used as a utility to pass the correct endpoint URI to `connect-ip-go`.
+- [water](https://github.com/songgao/water) - A TUN/TAP library for Go. Used for the native tunnel mode. Taught me everything I know about TUN/TAP devices.
+- [wireguard-go](golang.zx2c4.com/wireguard) - A WireGuard library for Go. Used very widely by the project too for rootless virtual tun networks, because its `netstack` implementation is very easy to use.
+- [wireshark](https://www.wireshark.org/) - I used Wireshark to debug both the official client and this tool during initial development. A real swiss army knife for network debugging.
+
+Special shoutout to [**@monkeywave**](https://github.com/monkeywave), one of the [friTap](https://github.com/fkie-cad/friTap) contributors who helped me decipher the last bit of information I needed to get this tool working. In fact if it wasn't for them, I would have probably given up on this project. They helped me and patiently guided me through the process of dumping TLS secrets from the official client. The issue is worth a read [if you are interested](https://github.com/fkie-cad/friTap/issues/38). One of the best experiences I had in the open-source community. Thank you!
+
+Another shoutout goes to [**@marten-seemann**](https://github.com/marten-seemann) for maintaining the entire quic-go ecosystem. I opened a few issues there as well and always got a helpful response. Thank you!
+
+## Disclaimer
+
+Please do NOT use this tool for abuse. At the end of the day you hurt Cloudflare, which is probably unfair as you get this stuff even for free, secondly you will most likely get this tool sanctioned and ruin the fun for everyone.
+
+The tool mimics certain properties of the official clients, those are mostly done for stability and compatibility reasons. I never intended to make this tool indistinguishable from the official clients. That means if they want to detect this tool, they can. I am not responsible for any consequences that may arise from using this tool. That is absolutely your own responsibility. I am not responsible for any damage that may occur to your system or your network. This tool is provided as is without any guarantees. Use at your own risk.
+
+While the tool was made with security considerations in mind, I am not a security expert nor an IT professional. I am just a hobbyist and this is just a hobby project. Again, use at your own risk. However security reports are welcome. Feel free to open an issue with your contact details and I will get back to you, so you can share your findings **IN PRIVATE**. Once there was enough time to fix the issue, I will credit you in the release notes and the findings can be made public. I appreciate any help in making this tool more secure.
+
+**This tool is not affiliated with Cloudflare in any way. The tool was neither endorsed nor reviewed by Cloudflare. It is an independent research project. Cloudflare Warp, Warp+, 1.1.1.1™, Cloudflare Access™, Cloudflare Gateway™ and Cloudflare One™ [are all registered trademarks/wordmarks](https://www.cloudflare.com/trademark/) of Cloudflare, Inc. If you are a Cloudflare employee and you think this project is in any way harmful, please open an issue and I will do my best to contact you and resolve the issue.**
+
+WireGuard™ is a [registered trademark](https://www.wireguard.com/trademark-policy/) of Jason A. Donenfeld.
\ No newline at end of file
diff --git a/staging/checksums.txt b/staging/checksums.txt
new file mode 100644
index 0000000..ff70437
--- /dev/null
+++ b/staging/checksums.txt
@@ -0,0 +1,15 @@
+2754ff58786297319b4a037dccda4aefe7a33587d5c1bee34ee4b6e86a3fbaa9  usque_4.2.1_android_arm64.zip
+1eb41e34bf4cd0b81e06222ef844cea75eb56229a62fe29c07cf8e7bd253357d  usque_4.2.1_darwin_amd64.zip
+762e2dc875669566207a3c776a53dc6bb50770da25f90e1ab69fbc53e91f8da1  usque_4.2.1_darwin_arm64.zip
+4117e20695078af9c11edecd1a826c009bbc7ea0b7f64458612b4198910bc313  usque_4.2.1_linux_amd64.zip
+c88b061c2a567f30813d7505637d1fb6fe7ec5898b5b61fd05122409fa5ad925  usque_4.2.1_linux_arm64.zip
+2954d4cb1927c954e47fb45c876fa47d262b745f0c8253808a3a5c9f5b5e799a  usque_4.2.1_linux_armv5.zip
+089763d3a6a3dc1c15cccc87110fdfbf5b90031d667e248aed453032c310f0d0  usque_4.2.1_linux_armv6.zip
+5e0025f6298d3822ef13b85960fc7c5845f8510e1ddd088ea87ea0f00d39cc88  usque_4.2.1_linux_armv7.zip
+6c125f6679e0549df18e69eab5208278426c00f802aa9733ac6f52b941796ec9  usque_4.2.1_linux_mips.zip
+59e65094f81f8a4fbe9bbdc6d3b4b99ef15cbe38793c9530f0bdd4223b432546  usque_4.2.1_linux_mips64.zip
+20b3fa8ab1f7cc5dd99ea9106deddbd6c52a5bbe89385bcf21b090f4aad4ccd8  usque_4.2.1_linux_mips64le.zip
+2e313c8eb34d36c29d61627f16503cf293209fcfb405e8516d9c95137da3771f  usque_4.2.1_linux_mipsle.zip
+be50fb3d9970d5356733ad41ab2a33b932eb1a1b7582062ddc40b5f6e95e1167  usque_4.2.1_windows_386.zip
+f6f7f0a1a2bc9bcc15cf563ec1f892d00690a92c086b23ed3211b802209099e7  usque_4.2.1_windows_amd64.zip
+52f62bc45dc7b0a1910c92f76286d1970b8ca76a4aee1aa62de22140f02af131  usque_4.2.1_windows_arm64.zip
diff --git a/usque/DECISIONS.md b/usque/DECISIONS.md
new file mode 100644
index 0000000..b9d8225
--- /dev/null
+++ b/usque/DECISIONS.md
@@ -0,0 +1,15 @@
+# Architectural Decisions: usque
+
+## [2026-12-09] ADR-001: Initial Slice Baseline
+
+- **Context:** Baseline documentation initialized via governance.
+- **Decision:** Adopting Living Folder Docs standard for this component.
+- **Consequences:** All future structural or contract changes must be recorded here.
+- **Rollback:** N/A (baseline adoption).
+
+## [2026-12-09] ADR-002: WARP carries default, Proton keeps specifics
+
+- **Context:** Verified 2026-12-09: Google via proton, rest via tun, SSH pinned via ens3.
+- **Decision:** On-connect hook pins gateway, WARP/Proton endpoints, and SSH peers via ens3 first, then flips default v4+v6 to TUN and re-asserts Proton specifics; on-disconnect restores ens3 default.
+- **Consequences:** Hooks must stay idempotent (`ip route replace`); endpoint parsing must never abort cutover.
+- **Rollback:** Stop `usque-nativetun` (down-hook restores ens3 default); stop `wg-quick@proton` for Proton-only revert.
diff --git a/usque/README.md b/usque/README.md
new file mode 100644
index 0000000..6149a7b
--- /dev/null
+++ b/usque/README.md
@@ -0,0 +1,72 @@
+# Split exit: Proton (Google/Spotify) + WARP (rest)
+
+Host split-tunnel exit node. Verified working 2026-12-09 (ALL-CHECKS-PASSED
+from `probe-split.sh`, run as root).
+
+## Traffic map
+
+| Traffic            | Path                              | Proof (2026-12-09)               |
+| ------------------ | --------------------------------- | -------------------------------- |
+| Google v4+v6       | `proton` (WireGuard, US-FREE#108, 16+14 CIDRs) | routes via proton; 204 on generate_204 v4+v6 |
+| Everything else v4 | `tun0` (usque nativetun, personal WARP/MASQUE) | 104.28.211.192, CDG/FR, warp=on |
+| Everything else v6 | `tun0`                            | IPv6 CDG/FR, warp=on             |
+| Spotify            | `tun0` (WARP) — tried Proton CIDRs, removed: no official feed, live traffic is Fastly/Akamai/GCP and missed the legacy list | measured per-endpoint, see below |
+| cloudflared tunnel | `tun0` (WARP) — Cloudflare edge over WARP is on-net and healthy; service active, edge connection present | `systemctl is-active cloudflared` + established :443 to edge |
+| SSH / control      | `ens3` pinned (gateway, WARP+Proton endpoints, established SSH peers pinned before the default flip) | session survived cutover |
+
+Exit IPs change over time; the table records one observation, not a contract.
+Tailscale exit-node peers inherit this table (the exit node forwards with the
+host routing table), so a peer using this host as exit node gets Google-US +
+rest-WARP too. SSH to the host stays on `ens3` (endpoint + peer pins installed
+before the default flip; this session survived the cutover).
+
+## Files
+
+| File | Role |
+| ---- | ---- |
+| `usque-nativetun.service` | systemd unit: `usque --config /etc/usque/config.json nativetun --on-connect/--on-disconnect ... --always-reconnect` |
+| `usque-up.sh` | connect hook: pins gw + WARP/Proton endpoints + SSH peers via ens3, then flips default v4+v6 to the TUN, re-asserts Proton specifics |
+| `usque-down.sh` | disconnect hook: restores the ens3 default from `/run/usque-gw` |
+| `install-root.sh` | one-shot root bootstrap (steps 1-5; re-runnable) |
+| `finish-root.sh` | root repair loop: hook log, tailscale install, default-route re-cut, probe |
+| `probe-split.sh` | verification: routes, interface-bound egress, handshake, units |
+| `run-as-root.sh` | sudo wrapper for non-interactive runs (password via env, never in files) |
+| `../staging/usque` | usque v4.2.1 linux_amd64 binary (sha256 verified against release checksums) |
+
+Live state (root-owned, not in repo): `/etc/usque/config.json` (mode 600,
+personal WARP identity), `/etc/systemd/system/usque-nativetun.service`,
+`/etc/usque/usque-{up,down}.sh` copies.
+
+## Proton side
+
+`../proton/render-config.sh` renders 16 Google v4 + 3 Spotify v4
+(best-effort legacy list: 78.31.8.0/21, 193.182.8.0/21, 194.68.28.0/22) +
+14 Google v6 CIDRs (from `gstatic.com/ipranges/goog.json`), keeps the
+dual-stack inner `Address`, strips `DNS`. Spotify publishes no official
+feed; part of its traffic already rides the Google ranges (GCP/CDN).
+Verify Spotify with: `getent ahosts ap-gew4.spotify.com` then
+`ip route get <ip>` (want `dev proton`).
+
+## Verification
+
+- 2026-12-09 `usque/finish-root.sh` as root: re-rendered Google-only Proton
+  (30 CIDRs, zero Spotify leftovers confirmed), restarted tunnel,
+  `probe-split.sh` ALL-CHECKS-PASSED (routes, Google 204 v4+v6, WARP trace
+  v4+v6 `warp=on`, fresh handshake), cloudflared `active` with edge
+  connection present, tailnet peers active over the exit node.
+- 2026-12-09 full smoke `usque/smoke-root.sh` as root: SMOKE-ALL-PASSED
+  (units active+enabled; logged in with v4+v6; forwarding on; defaults via
+  tun0; Google via proton with 204 both families; WARP FR warp=on v4+v6;
+  DNS resolves; Proton handshake fresh; usque log clean; SSH alive).
+- `tailscale status`: this host logged in and **offers exit node**
+  (100.105.220.29). Peer-side test pending (select it as exit node on an
+  online peer and confirm Google US + rest FR).
+- Note: after `tailscale up`, `/etc/resolv.conf` points at MagicDNS
+  (100.100.100.100); host resolution verified working.
+
+## Rollback
+
+- WARP only: `sudo systemctl stop usque-nativetun` (down-hook restores the
+  ens3 default; Proton split stays as before).
+- Proton only: `sudo bash ../proton/down.sh`.
+- Full revert: stop both units; host default is plain ens3 again.
diff --git a/usque/finish-root.sh b/usque/finish-root.sh
new file mode 100755
index 0000000..b3a2464
--- /dev/null
+++ b/usque/finish-root.sh
@@ -0,0 +1,60 @@
+#!/usr/bin/env bash
+# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
+# Stage 2 (root): finish what the dpkg lock blocked + diagnose the hook.
+#   sudo bash finish-root.sh   (TS_AUTHKEY env optional)
+# Idempotent; safe to re-run.
+set -uo pipefail
+
+echo "--- [A] usque service log (hook diagnostics) ---"
+journalctl -u usque-nativetun.service --no-pager -n 40 2>&1 | grep -vE '^\s*$' | tail -40
+echo "--- stored gateway: $(cat /run/usque-gw 2>/dev/null || echo MISSING-hook-never-ran) ---"
+
+echo "--- [B] tailscale install (waits out unattended-upgrades) ---"
+for i in $(seq 1 30); do
+	fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1 || break
+	echo "dpkg locked, waiting ($i/30)..."
+	sleep 10
+done
+if ! command -v tailscale >/dev/null 2>&1; then
+	apt-get install -y tailscale || echo "APT-FAILED (will retry next run)"
+fi
+
+echo "--- [C] forwarding + tailscale up ---"
+echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/99-tailscale.conf
+echo 'net.ipv6.conf.all.forwarding = 1' >> /etc/sysctl.d/99-tailscale.conf
+sysctl -p /etc/sysctl.d/99-tailscale.conf
+if command -v tailscale >/dev/null 2>&1; then
+	if tailscale status >/dev/null 2>&1; then
+		tailscale set --advertise-exit-node
+		tailscale status | head -8
+	elif [[ -n ${TS_AUTHKEY:-} ]]; then
+		tailscale up --advertise-exit-node --authkey="$TS_AUTHKEY"
+		tailscale status | head -8
+	else
+		echo "ACTION-NEEDED: run 'sudo tailscale up --advertise-exit-node' interactively, then approve in admin console."
+	fi
+fi
+
+echo "--- [D] default-route state ---"
+ip route show default
+if ! ip route show default | grep -q "dev tun"; then
+	echo "refreshing hooks+unit from repo, restarting usque-nativetun..."
+	SDIR="$(dirname "${BASH_SOURCE[0]}")"
+	install -m 755 "$SDIR/usque-up.sh" /etc/usque/usque-up.sh
+	install -m 755 "$SDIR/usque-down.sh" /etc/usque/usque-down.sh
+	install -m 644 "$SDIR/usque-nativetun.service" /etc/systemd/system/usque-nativetun.service
+	systemctl daemon-reload
+	systemctl restart usque-nativetun.service
+	sleep 10
+	journalctl -u usque-nativetun.service --no-pager -n 15 2>&1 | tail -15
+	ip route show default
+	ip -6 route show default | head -2
+fi
+
+echo "--- [E] probe ---"
+bash "$(dirname "${BASH_SOURCE[0]}")/probe-split.sh" || true
+
+echo "--- [F] cloudflared + tailnet ---"
+systemctl is-active cloudflared.service || echo "cloudflared NOT active"
+ss -tn state established 2>/dev/null | grep -qE ':(443|7844)\s' && echo "cloudflared edge connection present" || echo "no edge connection visible (check: sudo journalctl -u cloudflared -n 20)"
+tailscale status 2>/dev/null | head -4 || echo "tailscale status unavailable"
diff --git a/usque/install-root.sh b/usque/install-root.sh
new file mode 100755
index 0000000..4d6fbfd
--- /dev/null
+++ b/usque/install-root.sh
@@ -0,0 +1,92 @@
+#!/usr/bin/env bash
+# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
+# Root bootstrap for the Proton-Google/Spotify + WARP-rest split exit.
+#
+#   sudo bash install-root.sh [--name mywarp] [--authkey tskey-...]
+#
+# Steps (idempotent, safe to re-run):
+#   1. Install the usque binary (staged at ~/vpn/staging by the unprivileged
+#      prep; checksum already verified there).
+#   2. Register personal WARP once (skipped if /etc/usque/config.json exists).
+#   3. Install the usque-nativetun systemd unit + route hooks, enable + start.
+#   4. Re-render the Proton split config (Google+Spotify, v4+v6) and restart
+#      wg-quick@proton so its specifics exist before the tunnel default.
+#   5. Install Tailscale and advertise this host as an exit node (needs
+#      --authkey once, or an interactive `tailscale up` afterwards; admin
+#      console approval is a manual click).
+#
+# SSH safety: the on-connect hook pins the current gateway, the tunnel
+# endpoints and all established SSH peers BEFORE flipping the default, so
+# the session you run this from survives the cutover.
+set -euo pipefail
+
+NAME="split-warp"
+TS_AUTHKEY="${TS_AUTHKEY:-}"
+while [[ $# -gt 0 ]]; do
+	case "$1" in
+		--name) NAME="$2"; shift 2 ;;
+		--authkey) TS_AUTHKEY="$2"; shift 2 ;;
+		*) echo "usage: sudo bash $0 [--name NAME] [--authkey tskey-...]" >&2; exit 2 ;;
+	esac
+done
+
+SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
+STAGING="$SRC_DIR/../staging"
+
+[[ $EUID -eq 0 ]] || { echo "run as root (sudo bash $0)" >&2; exit 1; }
+
+echo "--- [1/5] usque binary ---"
+[[ -x $STAGING/usque ]] || { echo "missing $STAGING/usque" >&2; exit 1; }
+install -m 755 "$STAGING/usque" /usr/local/bin/usque
+usque version
+
+echo "--- [2/5] WARP registration (personal) ---"
+install -d -m 700 /etc/usque
+install -m 755 "$SRC_DIR/usque-up.sh" /etc/usque/usque-up.sh
+install -m 755 "$SRC_DIR/usque-down.sh" /etc/usque/usque-down.sh
+if [[ -f /etc/usque/config.json ]]; then
+	echo "config exists, skipping register"
+else
+	usque --config /etc/usque/config.json register -a -n "$NAME"
+	chmod 600 /etc/usque/config.json
+fi
+
+echo "--- [3/5] usque-nativetun service ---"
+install -m 644 "$SRC_DIR/usque-nativetun.service" /etc/systemd/system/usque-nativetun.service
+systemctl daemon-reload
+systemctl enable --now usque-nativetun.service
+sleep 8
+systemctl is-active usque-nativetun.service
+
+echo "--- [4/5] proton split (Google+Spotify, v4+v6) ---"
+bash "$SRC_DIR/../proton/render-config.sh"
+if systemctl is-active --quiet wg-quick@proton.service; then
+	systemctl restart wg-quick@proton.service
+else
+	systemctl enable --now wg-quick@proton.service
+fi
+sleep 3
+wg show proton | sed -n '1,8p'
+
+echo "--- [5/5] tailscale exit node ---"
+if ! command -v tailscale >/dev/null 2>&1; then
+	curl -fsSL https://tailscale.com/install.sh | sh
+fi
+echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/99-tailscale.conf
+echo 'net.ipv6.conf.all.forwarding = 1' >> /etc/sysctl.d/99-tailscale.conf
+sysctl -p /etc/sysctl.d/99-tailscale.conf
+if [[ -n $TS_AUTHKEY ]]; then
+	tailscale up --advertise-exit-node --authkey="$TS_AUTHKEY"
+else
+	echo "NO authkey given: run this yourself afterwards:"
+	echo "  sudo tailscale up --advertise-exit-node"
+	echo "then approve the exit node in the admin console (Machines > ... > Edit route settings)."
+fi
+tailscale status | head -8 || true
+
+echo
+echo "--- routes (expect: google->proton, default->tun) ---"
+ip route show default
+ip -6 route show default | head -2
+ip route get 142.250.190.78 | head -1
+echo "--- verify with: sudo bash $SRC_DIR/probe-split.sh ---"
diff --git a/usque/probe-split.sh b/usque/probe-split.sh
new file mode 100755
index 0000000..3c56c05
--- /dev/null
+++ b/usque/probe-split.sh
@@ -0,0 +1,46 @@
+#!/usr/bin/env bash
+# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
+# Verify the split: Google/Spotify via Proton, everything else via WARP,
+# on v4 and v6, for host-local traffic (exit-node peers inherit the host
+# routing table, so this also proves the exit path).
+#
+# Run as root for `wg` stats; route/curl checks work unprivileged too.
+#   sudo bash probe-split.sh
+set -uo pipefail
+
+TUN_IF="$(ls /sys/class/net/ 2>/dev/null | grep -E '^tun[0-9]+$' | head -1)"
+if [[ -z ${TUN_IF:-} ]]; then
+	echo "FAIL no tun interface (usque tunnel down?)"; FAIL=1; TUN_IF="tun0"
+fi
+FAIL=0
+check() { # $1 = label, $2 = actual, $3 = expected-substring
+	if [[ $2 == *"$3"* ]]; then printf 'ok   %-28s %s\n' "$1" "$2"; else printf 'FAIL %-28s %s (want *%s*)\n' "$1" "$2" "$3"; FAIL=1; fi
+}
+
+echo "--- interfaces ---"
+ip -o link show | grep -E 'proton|tun[0-9]|tailscale' || echo "(no proton/tun/tailscale interfaces?)"
+
+echo "--- routing ---"
+check "google v4 -> proton" "$(ip route get 142.250.190.78 2>/dev/null | head -1)" "proton"
+check "non-google v4 -> warp-tun" "$(ip route get 1.1.1.1 2>/dev/null | head -1)" "dev $TUN_IF"
+check "default v4 -> warp-tun" "$(ip route show default 2>/dev/null | head -1)" "dev $TUN_IF"
+if ip -6 route show default 2>/dev/null | grep -q .; then
+	check "default v6 -> warp-tun" "$(ip -6 route show default 2>/dev/null | head -1)" "dev $TUN_IF"
+	check "google v6 -> proton" "$(ip -6 route get 2a00:1450:4001:800::200e 2>/dev/null | head -1)" "proton"
+else
+	echo "FAIL no IPv6 default route"; FAIL=1
+fi
+
+echo "--- egress (interface-bound) ---"
+echo -n "google v4 via proton (expect 204): "; curl -4 -s -o /dev/null -w '%{http_code}\n' --max-time 15 --interface proton https://www.google.com/generate_204 2>/dev/null || { echo FAIL; FAIL=1; }
+echo -n "google v6 via proton (expect 204): "; curl -6 -s -o /dev/null -w '%{http_code}\n' --max-time 15 --interface proton https://www.google.com/generate_204 2>/dev/null || { echo "(v6-via-proton FAIL)"; FAIL=1; }
+echo -n "warp v4 exit (expect Cloudflare trace): "; curl -4 -s --max-time 15 --interface "$TUN_IF" https://cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -E '^(ip|loc|colo|warp)=' || { echo FAIL; FAIL=1; }
+echo -n "warp v6 exit: "; curl -6 -s --max-time 15 --interface "$TUN_IF" https://cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -E '^(ip|loc|colo|warp)=' || { echo "(v6-via-tun FAIL)"; FAIL=1; }
+echo "--- proton handshake ---"
+wg show proton latest-handshakes 2>/dev/null || echo "(wg needs root)"
+
+echo "--- services ---"
+systemctl is-active wg-quick@proton.service usque-nativetun.service 2>/dev/null || true
+command -v tailscale >/dev/null && tailscale status 2>/dev/null | head -5 || echo "(tailscale installed, logged out: run tailscale up)"
+
+[[ $FAIL -eq 0 ]] && echo ALL-CHECKS-PASSED || { echo SOME-CHECKS-FAILED; exit 1; }
diff --git a/usque/run-as-root.sh b/usque/run-as-root.sh
new file mode 100755
index 0000000..6c1f735
--- /dev/null
+++ b/usque/run-as-root.sh
@@ -0,0 +1,8 @@
+#!/bin/bash
+# Privilege wrapper for secret.run: runs "$@" under sudo using the askpass
+# helper (password arrives via VPN_SUDO_PASS env, never on a command line).
+# No secrets live in this file.
+set -uo pipefail
+export SUDO_ASKPASS=/tmp/opencode/askpass.sh
+export SUDO_ASKPASS_PROMPT="[sudo] password: "
+exec sudo -A "$@"
diff --git a/usque/smoke-root.sh b/usque/smoke-root.sh
new file mode 100755
index 0000000..51dcaa6
--- /dev/null
+++ b/usque/smoke-root.sh
@@ -0,0 +1,62 @@
+#!/usr/bin/env bash
+# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
+# Full smoke test for the split exit (root). Read-only except sysctl reads.
+# Exit 0 only if every check passes.
+set -uo pipefail
+FAIL=0
+ok()   { printf 'ok   %s\n' "$1"; }
+bad()  { printf 'FAIL %s\n' "$1"; FAIL=1; }
+
+echo "--- [1] units (active + enabled) ---"
+for u in usque-nativetun.service "wg-quick@proton.service" tailscaled.service; do
+	a="$(systemctl is-active "$u" 2>/dev/null || echo unknown)"
+	e="$(systemctl is-enabled "$u" 2>/dev/null || echo unknown)"
+	[[ $a == active && $e == enabled* ]] && ok "$u active+enabled" || bad "$u active=$a enabled=$e"
+done
+
+echo "--- [2] tailscale identity + exit-node advertisement ---"
+tailscale status >/dev/null 2>&1 && ok "tailscale logged in" || bad "tailscale logged out"
+TSIP="$(tailscale ip -4 2>/dev/null | head -1)"; TSIP6="$(tailscale ip -6 2>/dev/null | head -1)"
+[[ -n ${TSIP:-} ]] && ok "tailscale v4 $TSIP" || bad "no tailscale v4"
+[[ -n ${TSIP6:-} ]] && ok "tailscale v6 $TSIP6" || bad "no tailscale v6"
+tailscale status 2>/dev/null | head -6
+sysctl -n net.ipv4.ip_forward | grep -q 1 && ok "v4 forwarding" || bad "v4 forwarding off"
+sysctl -n net.ipv6.conf.all.forwarding | grep -q 1 && ok "v6 forwarding" || bad "v6 forwarding off"
+
+echo "--- [3] interfaces ---"
+for i in proton tun0 tailscale0; do
+	ip -o link show "$i" >/dev/null 2>&1 && ok "iface $i up" || bad "iface $i missing"
+done
+TUN_IF="$(ls /sys/class/net/ | grep -E '^tun[0-9]+$' | head -1)"
+
+echo "--- [4] routing table ---"
+ip route show default | grep -q "dev $TUN_IF" && ok "default v4 via $TUN_IF" || bad "default v4: $(ip route show default)"
+ip -6 route show default | grep -q "dev $TUN_IF" && ok "default v6 via $TUN_IF" || bad "default v6 missing"
+ip route get 142.250.190.78 | grep -q "dev proton" && ok "google v4 via proton" || bad "google v4 route"
+ip route get 1.1.1.1 | grep -q "dev $TUN_IF" && ok "non-google v4 via $TUN_IF" || bad "non-google route"
+ip -6 route get 2a00:1450:4001:800::200e 2>/dev/null | grep -q "dev proton" && ok "google v6 via proton" || bad "google v6 route"
+ip route show | grep -q "162.159.198.2.*via.*dev ens3\|via .* dev ens3" && ok "endpoint/SSH pins via ens3" || bad "no ens3 pins"
+
+echo "--- [5] egress ---"
+[[ $(curl -4 -s -o /dev/null -w '%{http_code}' --max-time 15 --interface proton https://www.google.com/generate_204) == 204 ]] && ok "google v4 via proton 204" || bad "google v4 via proton"
+[[ $(curl -6 -s -o /dev/null -w '%{http_code}' --max-time 15 --interface proton https://www.google.com/generate_204) == 204 ]] && ok "google v6 via proton 204" || bad "google v6 via proton"
+W4="$(curl -4 -s --max-time 15 --interface "$TUN_IF" https://cloudflare.com/cdn-cgi/trace | grep -E '^warp=')"
+[[ $W4 == "warp=on" ]] && ok "warp v4 on" || bad "warp v4: $W4"
+W6="$(curl -6 -s --max-time 15 --interface "$TUN_IF" https://cloudflare.com/cdn-cgi/trace | grep -E '^warp=')"
+[[ $W6 == "warp=on" ]] && ok "warp v6 on" || bad "warp v6: $W6"
+
+echo "--- [6] DNS (host resolver untouched) ---"
+getent ahosts www.google.com >/dev/null && ok "DNS resolves" || bad "DNS broken"
+grep -q '^nameserver' /etc/resolv.conf && ok "resolv.conf intact: $(grep '^nameserver' /etc/resolv.conf | head -1)" || bad "resolv.conf empty"
+
+echo "--- [7] tunnels health ---"
+HS="$(wg show proton latest-handshakes 2>/dev/null | awk '{print $2}')"
+NOW="$(date +%s)"
+AGE=$((NOW - HS))
+[[ $AGE -lt 300 ]] && ok "proton handshake ${AGE}s ago" || bad "proton handshake stale (${AGE}s)"
+journalctl -u usque-nativetun.service --no-pager --since "10 min ago" 2>/dev/null | grep -qi "error\|failed" && bad "usque errors in last 10min" || ok "usque log clean(10m)"
+
+echo "--- [8] ssh safety ---"
+ss -Htn state established '( sport = :22 )' | grep -q . && ok "ssh session alive" || bad "no ssh session?!"
+
+[[ $FAIL -eq 0 ]] && echo SMOKE-ALL-PASSED || { echo SMOKE-FAILED; exit 1; }
diff --git a/usque/usque-down.sh b/usque/usque-down.sh
new file mode 100755
index 0000000..653d94c
--- /dev/null
+++ b/usque/usque-down.sh
@@ -0,0 +1,24 @@
+#!/usr/bin/env bash
+# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
+# usque on-disconnect hook: fall back to the physical uplink.
+#
+# Restores the ens3 default from the gateway stored by usque-up.sh, so a
+# tunnel loss does not leave the box (or the Tailscale exit traffic) without
+# a default route. Idempotent.
+set -euo pipefail
+
+IFACE="${USQUE_IFACE:-unknown}"
+
+if [[ -f /run/usque-gw ]]; then
+	read -r GW DEV < /run/usque-gw
+	if [[ -n ${GW:-} && -n ${DEV:-} ]]; then
+		ip route replace default via "$GW" dev "$DEV" || true
+		echo "hook[disconnect]: default restored via $GW dev $DEV"
+		exit 0
+	fi
+fi
+
+# Fallback: DHCP-provided gateway is usually still valid.
+GW="$(ip route show 2>/dev/null | awk '/scope link/ {print $1}' | head -1)"
+echo "hook[disconnect]: no stored gateway; manual check needed (iface $IFACE)" >&2
+exit 0
diff --git a/usque/usque-nativetun.service b/usque/usque-nativetun.service
new file mode 100644
index 0000000..22794f0
--- /dev/null
+++ b/usque/usque-nativetun.service
@@ -0,0 +1,17 @@
+[Unit]
+Description=usque WARP native TUN (default route for split exit)
+After=network-online.target wg-quick@proton.service
+Wants=network-online.target
+# Proton first: its more-specific routes must exist before/while the tunnel
+# default is installed, so Google/Spotify never leaks via WARP mid-flap.
+
+[Service]
+Type=simple
+ExecStart=/usr/local/bin/usque --config /etc/usque/config.json nativetun --on-connect /etc/usque/usque-up.sh --on-disconnect /etc/usque/usque-down.sh --always-reconnect
+Restart=always
+RestartSec=5
+# MASQUE over QUIC benefits from bigger UDP buffers (see usque README).
+ExecStartPre=/bin/sh -c 'sysctl -w net.core.rmem_max=7500000 >/dev/null; sysctl -w net.core.wmem_max=7500000 >/dev/null; true'
+
+[Install]
+WantedBy=multi-user.target
diff --git a/usque/usque-up.sh b/usque/usque-up.sh
new file mode 100755
index 0000000..ebdd329
--- /dev/null
+++ b/usque/usque-up.sh
@@ -0,0 +1,109 @@
+#!/usr/bin/env bash
+# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
+# usque on-connect hook: install the split routing.
+#
+# Invoked by `usque nativetun --on-connect` on EVERY connect/reconnect with:
+#   USQUE_IFACE     tun interface name (e.g. tun0)
+#   USQUE_IPV4/6    internal WARP addresses (informational here)
+#   USQUE_ENDPOINT  MASQUE endpoint address the tunnel uses
+#
+# Design (host stays reachable):
+#   - The host default route stays via ens3 in the MAIN table until the very
+#     last step. Endpoint pins + established-SSH pins are installed FIRST,
+#     so flipping the default cannot lock out the current SSH session.
+#   - Google/Spotify stay on Proton (more-specific wg-quick routes win over
+#     the tunnel default by longest-prefix match); re-asserted here in case
+#     Proton restarted after usque.
+# Must be idempotent: use `ip route replace`.
+set -euo pipefail
+
+IFACE="${USQUE_IFACE:?USQUE_IFACE not set}"
+ENDPOINT="${USQUE_ENDPOINT:-}"
+
+GW="$(ip route show default | awk '/^default/ {print $3; exit}')"
+DEV="$(ip route show default | awk '/^default/ {print $5; exit}')"
+if [[ -z ${GW:-} || -z ${DEV:-} ]]; then
+	# No ens3 default (already flipped by an earlier run?): recover gateway
+	# from the stored file, else from DHCP lease, else fail loudly.
+	if [[ -f /run/usque-gw ]]; then
+		read -r GW DEV < /run/usque-gw
+	fi
+	[[ -n ${GW:-} && -n ${DEV:-} ]] || { echo "hook[connect]: no gateway found" >&2; exit 1; }
+fi
+echo "$GW $DEV" > /run/usque-gw
+
+pin_host_via_gw() {
+	# $1 = IP, IP:port, hostname or hostname:port (USQUE_ENDPOINT carries
+	# IP:port, e.g. 162.159.198.2:443). Never fatal: a bad pin must not
+	# abort the cutover (set -e would otherwise kill the whole hook).
+	local host="$1" iphost
+	[[ -z $host ]] && return 0
+	# Strip a trailing :port from IPv4/hostnames (not from bare IPv6: a
+	# bracketed [v6]:port form is unwrapped too).
+	if [[ $host =~ ^\[([0-9a-fA-F:]+)\](:[0-9]+)?$ ]]; then
+		iphost="${BASH_REMATCH[1]}"
+	elif [[ $host =~ ^([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)(:[0-9]+)?$ ]]; then
+		iphost="${BASH_REMATCH[1]}"
+	elif [[ $host =~ ^[0-9a-fA-F:]+$ && $host == *:* ]]; then
+		iphost="$host" # bare IPv6, no port possible without brackets
+	elif [[ $host =~ ^([^:]+)(:[0-9]+)?$ ]]; then
+		iphost="${BASH_REMATCH[1]}"
+	else
+		echo "hook[connect]: WARN cannot parse endpoint '$host', skipping pin" >&2
+		return 0
+	fi
+	if [[ $iphost == *:* ]]; then
+		ip -6 route replace "$iphost/128" via "$GW" dev "$DEV" || echo "hook[connect]: WARN pin $iphost failed" >&2
+	elif [[ $iphost =~ ^[0-9.]+$ ]]; then
+		ip route replace "$iphost/32" via "$GW" dev "$DEV" || echo "hook[connect]: WARN pin $iphost failed" >&2
+	else
+		for ip in $(getent ahostsv4 "$iphost" 2>/dev/null | awk '{print $1}' | sort -u); do
+			ip route replace "$ip/32" via "$GW" dev "$DEV" || echo "hook[connect]: WARN pin $ip failed" >&2
+		done
+	fi
+	return 0
+}
+
+# 1. Keep the tunnel underlay itself off the tunnel (avoids a routing loop
+#    on reconnect and keeps MASQUE signalling on the physical link).
+[[ -n $ENDPOINT ]] && pin_host_via_gw "$ENDPOINT"
+
+# 2. Keep the Proton WireGuard endpoint off the tunnel too (Proton rides the
+#    physical link; only its AllowedIPs payloads use the tunnel interface).
+PROTON_CONF="/etc/wireguard/proton.conf"
+if [[ -f $PROTON_CONF ]]; then
+	EP="$(sed -n 's/^Endpoint[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | cut -d: -f1 | tr -d '[]')"
+	[[ -n $EP ]] && pin_host_via_gw "$EP"
+fi
+
+# 3. SSH guard: pin every currently-established SSH peer so existing (and new)
+#    SSH sessions survive the default-route flip.
+while read -r peer; do
+	[[ -n $peer ]] && { ip route replace "$peer/32" via "$GW" dev "$DEV" || echo "hook[connect]: WARN ssh pin $peer failed" >&2; }
+done < <(ss -Htn state established '( sport = :22 )' 2>/dev/null | awk '{print $5}' | cut -d: -f1 | sort -u)
+
+# 4. Flip the defaults through the WARP tunnel (last step, after all pins).
+ip route replace default dev "$IFACE"
+if ip -6 route show default 2>/dev/null | grep -q .; then
+	ip -6 route replace default dev "$IFACE"
+else
+	ip -6 route add default dev "$IFACE"
+fi
+
+# 5. Re-assert Proton specifics (in case Proton came up after usque).
+if [[ -f $PROTON_CONF ]] && wg show proton >/dev/null 2>&1; then
+	while read -r cidr; do
+		[[ -n $cidr ]] && ip route replace "$cidr" dev proton 2>/dev/null || true
+	done < <(sed -n 's/^AllowedIPs[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | tr ',' '\n' | grep -v ':' | awk '{$1=$1};1')
+	while read -r cidr6; do
+		[[ -n $cidr6 ]] && ip -6 route replace "$cidr6" dev proton 2>/dev/null || true
+	done < <(sed -n 's/^AllowedIPs[[:space:]]*=[[:space:]]*//p' "$PROTON_CONF" | head -1 | tr ',' '\n' | grep ':' | awk '{$1=$1};1')
+fi
+
+# 6. Loose reverse-path filtering on tunnel interfaces (asymmetric paths are
+#    normal here: out via tun, control via ens3).
+for i in "$IFACE" proton tailscale0; do
+	[[ -e /proc/sys/net/ipv4/conf/$i/rp_filter ]] && echo 2 > /proc/sys/net/ipv4/conf/$i/rp_filter || true
+done
+
+echo "hook[connect]: default via $IFACE (gw $GW dev $DEV pinned)"
```
<!-- END_GIT_DIFF -->
