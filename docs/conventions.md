# Conventions — vpn-split-exit

## Universal DateTime Standard

UTC at rest; ISO-8601 with offset at API boundaries; inject clocks in scripts that timestamp; dual-representation for future events; infrastructure runs `TZ=UTC`.

## SOLID Programming Guidelines

SRP one reason to change per script; OCP extend via new hook/script not edits to working paths; LSP hooks stay interchangeable; ISP small focused scripts; DIP depend on `mihomo/render-mihomo-config.sh` output contract, not internals. Pragmatic guardrails: no speculative abstractions, no cleanup beyond scope.

## Universal Financial Ledger Standard

No financial mutations in this repo. If ever added: snapshot-on-write, `$ifNull` precedence, discrepancy alerting, deep config merging.

## Defensive Shell Protocol (DSP)

- Every `*.sh` starts `set -euo pipefail` (plus `-u` safe reads).
- Never mask data-command errors with `2>/dev/null` except reachability probes where failure is the signal (curl/status paths) — and then handle the failure branch explicitly.
- Never `echo` secrets; mask keys (`PrivateKey=<redacted>` in DRY_RUN).
- Idempotent scripts: safe to re-run (`mihomo/install-service.sh`, `ts-relay/install.sh`, hooks use `ip route replace`).
- Sidecar isolation: generated system files (`/etc/wireguard/proton.conf`, `/etc/usque/*`, `/etc/mihomo/config.yaml`, systemd drop-ins) are sidecars, never edited in place.

## Living Folder Docs Standard

Each slice keeps colocated `README.md` + `DECISIONS.md` with code pointers. One-line pointer at top of primary scripts: `# Sibling Docs: <slice>/README.md | Decisions: <slice>/DECISIONS.md`. Sync rule: domain or contract change updates sibling docs in the same change.

## Edit Tool Discipline

Native `edit`/`write` tools only for creating or modifying files. Banned for edits: python, shell, heredocs, `sed -i`. Shell stays read-only for file content (grep, cat, diff, ls, git status). Non-unique anchors fail loudly, never forced.

## Task-Number Reference Discipline

Task numbers live only in code comments, CHANGELOG entries, task files, history archives, and HTML comments. Never in prompt prose, headings, or skill instructions.

## Verification

Test-suite runs start with `rtk test <cmd>`; on failure re-run raw for diagnostics. `bash -n` for every edited shell script. `git check-ignore -v` for every secret path before any staging. No completion claim without exit 0 + recorded evidence.
