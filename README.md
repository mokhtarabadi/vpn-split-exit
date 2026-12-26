# vpn-split-exit

Headless-Linux exit node where **one Mihomo process** owns all routing and both upstream tunnels. Domain/SNI matching routes AI services (OpenAI, Anthropic, Gemini, Grok/xAI), Google, and Spotify through a **Proton WireGuard** outbound (US), while all other traffic exits through a **native Cloudflare WARP MASQUE** outbound (`type: masque`). The host advertises itself as a **Tailscale exit node**, so peers inherit the split. Full IPv4 + IPv6 on both exits.

## How It Works

```
host apps ─┐
Tailscale  ├─► mihomo0 TUN (rule 9000 / table 2022) ─┬─► via-proton    (type: wireguard, US) AI (incl. Grok/xAI) · Google · Spotify
Docker ────┘                                          ├─► via-warp      (type: masque, 443/QUIC) everything else
                                                      ├─► via-physical  (ens3) replies for public :22 · :443
                                                      └─► via-tailscale (tailscale0) 100.64.0.0/10 · *.ts.net
```

- Single-process routing: no kernel WireGuard interfaces, no `usque-warp-socks` sidecar, no custom iptables marks.
- Inbound services (`sshd` `:22`, `ts-sni-relay` `:443`) receive locally and pin replies to `ens3` via `SRC-PORT` rules.
- Tailscale exit-node transit and Docker bridge egress (`tun.include-interface`) are captured into `mihomo0` and routed by the same domain rules; loopback-bound published ports are unaffected (ADR-008).
- `cloudflared` runs as dedicated system user `cloudflared` (UID in `tun.exclude-uid`) so its QUIC tunnel dials bypass the TUN.

## Layout

- `mihomo/` — routing brain (renderer, installer, systemd unit, unified probe). See `mihomo/README.md` and `mihomo/DECISIONS.md`.
- `ts-relay/` — hardened unprivileged dual-stack TLS SNI relay for `*.tailscale.com` on `:443` + phone client config. See `ts-relay/README.md` and `ts-relay/DECISIONS.md`.
- `staging/` — pinned checksums (`checksums.txt`) and `DECISIONS.md`. Binaries are gitignored.
- `tasks/` — Kanban task files (source of truth).

## Fresh-Host Installation Runbook

1. **Credentials (root-owned, never committed):**
   - Place Proton WireGuard config at `/etc/wireguard/proton.conf` (`chmod 600`).
   - Place WARP MASQUE credentials at `/etc/usque/config.json` (`chmod 600` or `640`). On a brand-new host without an existing file, generate it once with a temporary `usque v4.2.1` binary (checksum in `staging/checksums.txt`): `sudo usque --config /etc/usque/config.json register -a -n split-warp`, then remove the temporary binary before running `mihomo/install-service.sh`.
   - If running Cloudflare Tunnel, place its token at `/etc/cloudflared/token`.
2. **Preview rendered config (no root, secrets masked):**
   ```bash
   DRY_RUN=1 bash mihomo/render-mihomo-config.sh
   ```
3. **Install & start Mihomo (Proton WG + native WARP MASQUE + `cloudflared` UID exclusion):**
   ```bash
   sudo bash mihomo/install-service.sh
   ```
   Select a routing preset via `PRESET=full|proton|warp|split` (default `full`; e.g., `sudo PRESET=proton bash mihomo/install-service.sh` then `PRESET=proton bash mihomo/probe-mihomo.sh`). See `mihomo/README.md` and `mihomo/DECISIONS.md` (ADR-019).
   On a fresh host where `mihomo.service` is not yet active, open a second SSH session to confirm no lockout, then run:
   ```bash
   sudo systemctl enable --now mihomo.service
   ```
4. **Install & start `ts-sni-relay` (`:443` as unprivileged `ts-relay` user):**
   ```bash
   sudo bash ts-relay/install.sh
   ```
5. **Enable Tailscale exit node (if not already advertised):**
   ```bash
   sudo tailscale up --advertise-exit-node
   ```
6. **Run full verification matrix:**
   ```bash
   bash mihomo/probe-mihomo.sh
   ```

## Verification & Safety

- `bash mihomo/probe-mihomo.sh` — verifies `mihomo0` + IPv6 + rule 9000, retired kernel/`usque` units, `via-warp` `Masque` outbound, real-IP `redir-host` DNS (v4+v6, no `fake-ip`), Proton US + WARP v4/v6 exits, AI/Google/Spotify chains, real UDP/123 SNTP round-trips via both exits + fail-closed Mihomo journal check, `cloudflared` readiness, `ts-sni-relay` allow/drop/non-TLS EOF, container transit, and external `:22`/`:443` reachability.
- `/etc/wireguard/proton.conf`, `/etc/usque/config.json`, `/etc/cloudflared/token`, and `/etc/mihomo/config.yaml` are never committed or read by agents.
- Rollback: `sudo systemctl disable --now mihomo.service` returns the host to raw direct egress.
