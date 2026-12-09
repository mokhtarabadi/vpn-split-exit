# Slice: proton

## Duties

Google-only Proton WireGuard split tunnel: render full-tunnel Proton download into `/etc/wireguard/proton.conf` with Google CIDRs, keep SSH on the physical default route.

## Files

- `SETUP.md` — full setup, reuse, uninstall, troubleshooting guide.
- `render-config.sh` — rewrites AllowedIPs to Google v4+v6, drops DNS, keeps dual-stack Address. Supports `DRY_RUN=1` masked preview.
- `up.sh` / `down.sh` — manual bring-up/teardown (systemd owns the normal path).
- `status.sh` — one-screen unit/handshake/route/reachability state.
- `probe-egress.sh` — one-shot proof of tunnel exit IP via temporary 1.1.1.1 route.
- `install-service.sh` — installs systemd drop-in, enables boot persistence.
- `systemd/10-split-tunnel.conf.in` — drop-in template re-rendering config before `wg-quick` reads it.
- `proton.conf` — real Proton download with PrivateKey. SECRET, gitignored, `600`. Never commit.
- `proton.conf.example` — redacted shape reference (no keys).

## Key Risks & Invariants

- Full-tunnel `AllowedIPs 0.0.0.0/0` kills SSH on headless hosts; rendered config must stay Google-scoped.
- `/etc/wireguard/proton.conf` is a sidecar regenerated from `proton.conf`; never hand-edit it.
- `DNS` line must stay dropped (no resolved/NetworkManager), `/etc/resolv.conf` untouched.
