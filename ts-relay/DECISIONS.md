# Architectural Decisions: ts-relay

## [2026-12-11] ADR-001: Import relay/mihomo/xray as ts-relay slice

- **Context:** Phone-side Mihomo configs, Xray Hysteria2 server config, and the SNI relay lived outside the repo (session zip + /tmp). The repo needed one governed home for them with sanitized secrets and English-only docs.
- **Decision:** New `ts-relay/` slice: relay files at slice root, phone configs in `ts-relay/clients/`, Xray files in `ts-relay/server/`, `SETUP.md` rewritten to these paths, `DECISIONS.md` baseline here. Shell scripts normalized to `set -euo pipefail` (DSP) and carry the one-line sibling-docs pointer.
- **Consequences:** One import path for relay+mihomo+xray; `SETUP.md` is the only setup doc for this slice.
- **Rollback:** Delete `ts-relay/`; live services untouched (no root run during import).

## [2026-12-11] ADR-002: Scope split port 22 vs 443

- **Context:** Server default route points into a tunnel, so inbound replies need policy routing. SSH (:22) and the SNI relay (:443) had been covered by one legacy multiport mark rule, coupling two unrelated concerns.
- **Decision:** Strict split: `ts-relay/ts-relay-net.sh` owns ONLY port 443 (mark `0x1` / table 100); `usque/ssh-link.sh` owns ONLY port 22 (mark `0x2` / table 101). `install.sh` deletes the legacy multiport (22,443) rule on deploy. Table/mark numbers intentionally differ to avoid cross-slice coupling.
- **Consequences:** Each slice deploys and rolls back independently; deploy order is ssh-link first (port 22 never uncovered), then ts-relay reinstall.
- **Rollback:** Re-add the multiport rule is NOT the rollback; rollback is `systemctl disable --now ts-sni-relay` (relay) and `systemctl disable --now usque-ssh-link` + delete rule 1001/table 101 (SSH), each independent.
