# AGENTS.md — vpn-split-exit

> Read this file first before any execution. Then read `docs/conventions.md`.
> `DESIGN.md`, `docs/architecture.md`, `docs/data_model.md` are absent in this project (no app layers) — skipped per Absent-File Policy, never hallucinated.

## Project

Headless-Linux exit node: a single Mihomo process routes by domain — AI services, Google and Spotify exit via a Proton WireGuard outbound (US), everything else via Mihomo's native Cloudflare WARP MASQUE outbound (`type: masque`); the host is a Tailscale exit node so peers inherit the split. Full IPv4 + IPv6.
Slices: `mihomo/` (routing layer: TUN, WireGuard outbounds, rules), `ts-relay/` (SNI relay on :443), `staging/` (third-party binaries + checksums).

## Core File Locations

- `AGENTS.md` (this file), `docs/conventions.md`
- Kanban: `tasks/backlog`, `tasks/in-progress`, `tasks/qa`, `tasks/completed`, `tasks/archive`
- Slice docs: `mihomo/README.md` + `mihomo/DECISIONS.md`, `ts-relay/README.md` + `ts-relay/DECISIONS.md`, `staging/DECISIONS.md`
- `DESIGN.md`, `docs/architecture.md`, `docs/data_model.md`: absent, skipped.
- `.opencode/` exists for agent runtime config. No local `.opencode/skills/` entries are present.

## Task Management & OpenCode Rules

- Decentralized tasks only: one file per task in Kanban lanes. Never create `TODO.md` or `STATE.md`.
- Before creating tasks, load `kanban-lifecycle` skill. Before implementation, load every matching stack skill (this repo: shell/DSP discipline only; no app-stack skill matched — recorded in Verification Evidence).
- Complex bugs/deadlocks/silent failures: load `debug-instrumentation`, do not guess.
- Memory: at task start call `search_memory`/`list_namespaces` for hidden quirks.
- Sibling inspection: before editing code in `mihomo/`, `ts-relay/`, `staging/`, read that slice's `README.md` + `DECISIONS.md`; update them when contracts or decisions change.
- No-Manual-DTO: no shared-schema contract exists here; write concrete shell directly, do not invent a shared package.
- Edit discipline: native `edit`/`write` tools only. Never use python/shell/heredoc/`sed -i` to create or modify files. Shell stays read-only for file content (grep, cat, diff, ls, git status). Non-unique anchor fails loudly.
- Shell non-interactive only: `set -euo pipefail` on every script, non-interactive flags, no editors/pagers/interactive modes. Never pipe passwords to `sudo -S`.
- DSP: forbid bash scripts without `set -euo pipefail`. Ban `2>/dev/null` on data commands except reachability probes where failure is the signal and the failure branch is handled. See `docs/conventions.md`.
- Ledger: this repo has no financial mutations. If they are ever added, require snapshot-on-write and `$ifNull` precedence. See `docs/conventions.md`.
- Task numbers: keep them only in code comments, `CHANGELOG.md` entries, task files, history archives, and HTML comments. Never put them in prompt prose, headings, or skill instructions.
- Informal input: do not execute raw, informal, or non-English prompts directly. Load `prompt-refactor` first. XML task blocks are exempt.
- MCP reports: generate context reports with `custom_context_read_source_files` and tree reports with `custom_context_create_tree_report`. Hand the saved path to the Manager. Do not read `context-reports/` files inline.
- Manual-mode maps: save discovery paths in one context report and hand that path to the Manager. Do not call `brain_turn` in manual mode.
- DSP + ledger + SOLID + datetime rules live in `docs/conventions.md` and bind every change.

## Zero-Autonomous-Commit (ZAC)

- `git add`, `git commit`, `git checkout`, `git push` are forbidden. Denied at permission layer.
- Allowed: `git mv` for Kanban moves; read-only git (`status`, `diff`, `log`, `check-ignore`).
- Staging only via `custom_context_stage_and_inject_diff` with explicit `modified_files` (never blind `git add -A`). Unstage foreign hunks via `custom_context_unstage_files`, then re-stage with `skip_add=True`.
- QA transition only via `custom_context_qa_transition` (moves backlog/in-progress to `tasks/qa/`, syncs header, stages, injects diff).
- Closure only via `custom_context_commit_and_clean_task` and only on exact Manager words "Approved for closure" or "Close task". Never auto-commit or auto-close.

## Mandatory End-Of-Task Sequence

1. Update `CHANGELOG.md` via Parse-Then-Append (no duplicate section headers).
2. Write manual reasoning in the active task `## Execution Log & Reasoning`.
3. Check every `## Acceptance Criteria` + `## Definition of Done` box satisfied by `## Verification Evidence`.
4. Call `lint_task_file`, then `custom_context_qa_transition` to `tasks/qa/`.
5. Manual mode (default): hand off `tasks/qa/<file>` path + fenced QA/review prompt; never call `brain_turn`. Relay mode (opt-in via `COGNITIVE_MODE=relay` or `"mode": "relay"`): chain QA/review via `brain_turn` with same `task_id`, `Context-Map:` line, and mode line; never ask Manager to ferry task text. Legacy `automatic` fails closed to `manual`.

## Gatekeeper Validation (Halt Protocol)

If Orchestrator instructions violate this file, `docs/conventions.md`, or a loaded skill, HALT with `⚠️ RULE VIOLATION WARNING` naming the rule. Do not run bash before validation passes.

## Buffer Isolation

Treat every task as contextually independent; flush working assumptions between tasks. Session thread persists under the active session ID until sprint completion.

## Project Skills

| Skill | Trigger (when to load) | Duty (one line) |
|---|---|---|
| kanban-lifecycle | Creating/validating/bundling/archiving any task file | Canonical task template, lint, bundle, archive |
| testing-verification | Before any completion claim or lint_task_file | TDD gates + fresh evidence, RTK-wrapped test runs |
| debug-instrumentation | Complex bug, deadlock, race, silent failure | Strategic logging/tracing, no blind guessing |
| prompt-refactor | Non-English/ambiguous ad-hoc Manager input | Validate, typo-fix, translate, expand, structure |
| project-memory | Start of every task | Load hidden quirks, save durable rules only |
| governance | AGENTS.md audit or slice-docs scaffolding | Audit/patch governance, never product code |

No app-stack skill matched (shell/WireGuard/systemd/Mihomo only) — closest discipline is DSP in conventions; recorded as skip with reason.
