# vpn-split-exit

Headless-Linux split exit: Google traffic through Proton WireGuard, everything else through usque WARP, shareable as a Tailscale exit node. SSH stays on the physical link by design.

## Layout

- `proton/` — WireGuard split tunnel (Google-only). See `proton/README.md` (setup) + `proton/DECISIONS.md`.
- `usque/` — WARP nativetun unit + connect/disconnect route hooks. See `usque/README.md` + `usque/DECISIONS.md`.
- `ts-relay/` — TLS SNI relay for `*.tailscale.com` + Mihomo clients + Xray server. See `ts-relay/README.md` + `ts-relay/DECISIONS.md` (ADR-001 import, ADR-002 scope split 22/443).
- `staging/` — third-party usque release artifacts + checksums. Upstream README kept as-is. See `staging/DECISIONS.md`.
- `tasks/` — Kanban task files (source of truth).

## Quick start

1. Download a Proton WireGuard config to `proton/proton.conf` (never commit it — see `.gitignore`).
2. `DRY_RUN=1 bash proton/render-config.sh` (key masked preview).
3. `sudo bash proton/install-service.sh`, then `sudo bash proton/status.sh`.
4. For the full split exit: `sudo bash usque/install-root.sh`, verify with `sudo bash usque/probe-split.sh`.

## Safety

- `proton/proton.conf` holds a WireGuard private key (`600`, gitignored, never sent in chat).
- Rotating a leaked config means generating a new one in the Proton panel.
- Hands never `git add/commit/push`; user pushes manually after verifying `git status`.
