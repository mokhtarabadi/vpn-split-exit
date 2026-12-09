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
