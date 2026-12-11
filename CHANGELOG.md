# Changelog

## [Unreleased]

### Added

- Governance baseline: `AGENTS.md`, `docs/conventions.md`, project `opencode.json` (ZAC deny set), root `README.md`, slice `README`/`DECISIONS` pointers.
- Safe-public-repo prep: `.gitignore` covering `proton/proton.conf`, secrets, binaries, zips, runtime state; `proton/proton.conf.example` redacted template.
- SSH reply-path fix: `usque/ssh-link.sh` + `usque/usque-ssh-link.service` (sport-22 mark `0x2` → table 101 via physical gateway; covers new/roaming peer IPs that on-connect peer pins miss; ADR-003).
- ts-relay slice: `ts-relay/` SNI relay (443-only, table 100/mark `0x1`) + `clients/` Mihomo yamls + `server/` Xray Hysteria2 (secrets as placeholders, ADR-001/002).
- ts-relay docs: `SETUP.md` notes `SKIP_SYSTEM_IPV6_CHECK=1` for clients on v6-less LANs (forces TUN v6 + AAAA via the v6-capable exit node).
- ts-relay docs: `SETUP.md` names the bindhosts module for phone hosts entries (custom rules only, force-reset recovery).
- Governance audit: `.gitignore` covers `.opencode/goal-gc.log`; `docs/conventions.md` gains Task-Number Reference Discipline.

### Changed

- Audit & harden (Task 04): fixed `default via` parsing in `usque/usque-up.sh`, installed `ssh-link.sh` + `usque-ssh-link.service` via `usque/install-root.sh` using `/etc/usque/ssh-link.sh`, enforced `set -euo pipefail` across all `*.sh`, consolidated `probe-split.sh` checks, removed duplicate `ts-relay-net.sh` call in `ts-relay/install.sh`, and synced `usque/README.md` + `usque/DECISIONS.md` (ADR-004).

### Removed

- Obsolete one-off/redundant scripts: `usque/finish-root.sh`, `usque/run-as-root.sh`, and `usque/smoke-root.sh` (checks merged into `usque/probe-split.sh`).
