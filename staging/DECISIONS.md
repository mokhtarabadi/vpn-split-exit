# Architectural Decisions: staging

## [2026-12-09] ADR-001: Initial Slice Baseline

- **Context:** Baseline documentation initialized via governance.
- **Decision:** Adopting Living Folder Docs standard for this component. Upstream `staging/README.md` (usque project doc) is kept verbatim and never edited.
- **Consequences:** Local staging notes live here; binary + zips stay gitignored and are fetched via release + `checksums.txt`.
- **Rollback:** N/A (baseline adoption).
