# Architectural Decisions: proton

## [2026-12-09] ADR-001: Initial Slice Baseline

- **Context:** Baseline documentation initialized via governance.
- **Decision:** Adopting Living Folder Docs standard for this component.
- **Consequences:** All future structural or contract changes must be recorded here.
- **Rollback:** N/A (baseline adoption).

## [2026-12-09] ADR-002: Google-only split keeps SSH alive

- **Context:** Headless host over plain SSH, no console fallback.
- **Decision:** `render-config.sh` narrows AllowedIPs to Google v4+v6 CIDRs; systemd drop-in re-renders before `wg-quick` reads config; failure keeps tunnel down instead of installing a full tunnel.
- **Consequences:** SSH default route untouched; Google additions require editing `GOOGLE_CIDRS`/`GOOGLE_IPV6`.
- **Rollback:** Re-run `install-service.sh` after editing ranges.
