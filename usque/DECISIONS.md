# Architectural Decisions: usque

## [2026-12-09] ADR-001: Initial Slice Baseline

- **Context:** Baseline documentation initialized via governance.
- **Decision:** Adopting Living Folder Docs standard for this component.
- **Consequences:** All future structural or contract changes must be recorded here.
- **Rollback:** N/A (baseline adoption).

## [2026-12-09] ADR-002: WARP carries default, Proton keeps specifics

- **Context:** Verified 2026-12-09: Google via proton, rest via tun, SSH pinned via ens3.
- **Decision:** On-connect hook pins gateway, WARP/Proton endpoints, and SSH peers via ens3 first, then flips default v4+v6 to TUN and re-asserts Proton specifics; on-disconnect restores ens3 default.
- **Consequences:** Hooks must stay idempotent (`ip route replace`); endpoint parsing must never abort cutover.
- **Rollback:** Stop `usque-nativetun` (down-hook restores ens3 default); stop `wg-quick@proton` for Proton-only revert.

## [2026-12-11] ADR-003: Reply-path policy route for all inbound SSH

- **Context:** Step-3 peer pins in `usque-up.sh` cover only SSH sessions established
  *before* the default flip. SSH from new/roaming peer IPs (mobile carriers, fresh
  sessions) stalls: replies egress via the tunnel default and the handshake never
  completes — same asymmetric blackhole previously found on :443 (verified via
  external timeout vs. local success).
- **Decision:** New standalone `usque/ssh-link.sh` (idempotent): locally-generated
  TCP sport 22 is marked (`0x2`) and routed via dedicated table 101 (default via
  the physical gateway). New `usque/usque-ssh-link.service` (oneshot,
  `RemainAfterExit=yes`) runs it for reboot safety. No edits to working hook
  paths (OCP); table/mark numbers intentionally differ from ts-relay's
  (table 100 / mark 0x1) to avoid cross-repo coupling.
- **Consequences:** SSH stays reachable from any peer IP, including roaming ones;
  all other server traffic untouched (mark-scoped). Gateway auto-detected from
  the main table with `/run/usque-gw` fallback.
- **Rollback:** `systemctl disable --now usque-ssh-link`; delete the mark rule
  (`iptables -t mangle -D OUTPUT -p tcp --sport 22 -j MARK --set-mark 0x2`),
  rule 1001 and table 101.

## [2026-12-11] ADR-004: Consolidate probe/bootstrap scripts and harden hook/ssh-link paths

- **Context:** Audit against upstream `usque` v4.2.1 docs and DSP revealed redundant one-off scripts (`finish-root.sh`, `run-as-root.sh`, `smoke-root.sh`), `set -uo pipefail` instead of `set -euo pipefail`, a `default via` parsing bug in `usque-up.sh` on reconnect, and `usque-ssh-link.service` pointing at the repo path instead of `/etc/usque/ssh-link.sh`.
- **Decision:** Remove `finish-root.sh`, `run-as-root.sh`, and `smoke-root.sh` after merging forwarding/DNS/SSH/service checks into `probe-split.sh`; fix `default via` parsing in `usque-up.sh`; install `ssh-link.sh` and `usque-ssh-link.service` in `install-root.sh` using `/etc/usque/ssh-link.sh`.
- **Consequences:** Single consolidated verification script (`probe-split.sh`), DSP-compliant `set -euo pipefail` across all scripts, and reboot-safe `/etc/usque/` service paths.
- **Rollback:** Restore removed scripts from git history; revert `usque-ssh-link.service` and `install-root.sh`.
