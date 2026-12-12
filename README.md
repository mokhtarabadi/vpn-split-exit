# vpn-split-exit

Headless-Linux exit node where **Mihomo is the only routing decision maker**. Traffic is matched by domain (AI services, Google, Spotify) and sent through a Proton WireGuard outbound (US) or the WARP path; everything else goes through WARP. WARP itself is carried by a small `usque` MASQUE adapter because Cloudflare's WARP WireGuard endpoint is unreachable from this host (ADR-007). The host advertises itself as a **Tailscale exit node**, so peers inherit the same split. Full IPv4 + IPv6 on both exits.

## How it works

```
host apps ─┐
Tailscale  ├─► mihomo0 TUN (rule 9000 / table 2022) ─┬─► via-proton  (WireGuard, US)   AI · Google · Spotify
transit ───┘                                          ├─► via-warp    (SOCKS5 → usque MASQUE) everything else
                                                      │    via-physical(ens3)  replies for public :22 · :443
                                                      └─► via-tailscale(tailscale0) 100.64.0.0/10 · *.ts.net
```

- No kernel WireGuard interfaces, no custom iptables marks, no hook scripts at runtime.
- Inbound delivery to local services is unaffected; replies are pinned out of `ens3` by `SRC-PORT` rules.
- Tailscale exit-node transit is captured and routed by the same rules.
- Docker bridges are captured at TUN ingress (`include-interface`), so container traffic itself follows the same rules; loopback-bound published ports are unaffected (ADR-008).

## Layout

- `mihomo/` — the routing brain (renderer, installer, systemd units, probe). See `mihomo/README.md` + `mihomo/DECISIONS.md`.
- `ts-relay/` — TLS SNI relay for `*.tailscale.com` on `:443` (still required; Mihomo has no SNI relay listener). See `ts-relay/README.md` + `ts-relay/DECISIONS.md`.
- WARP transport: `usque-warp-socks.service` (MASQUE on 443/QUIC → local SOCKS5). Cloudflare's WARP WireGuard endpoint is blocked from this host, so WARP rides MASQUE; Mihomo still owns routing (ADR-007).
- `staging/` — third-party release artifacts + `checksums.txt` (usque, mihomo). Binaries are gitignored.
- `tasks/` — Kanban task files (source of truth).

## Quick start (fresh host)

1. Place a Proton WireGuard config at `/etc/wireguard/proton.conf` (mode 600; never commit it anywhere).
2. `DRY_RUN=1 bash mihomo/render-mihomo-config.sh` — masked preview, no root.
3. `sudo bash mihomo/install-service.sh` — installs Mihomo + the `usque` WARP adapter + real config (rendered under sudo) + units; restarts if already running. If it reports a missing WARP account, run `sudo usque --config /etc/usque/config.json register -a -n split-warp` and re-run this step.
4. Open a new SSH session, then `sudo systemctl enable --now mihomo.service`.
5. `bash mihomo/probe-mihomo.sh` — full verification matrix.

## Verification

- `bash mihomo/probe-mihomo.sh` — TUN, rule 9000, per-exit traces (v4+v6), AI/Google/Spotify chains, listeners, Tailscale, Docker.
- `DRY_RUN=1 bash mihomo/render-mihomo-config.sh` — config shape without secrets.
- Root-only checks (`wg` is gone; these replace it): `sudo -n stat` on secret files, `ip rule`, `journalctl -u mihomo`.

## Safety

- `/etc/wireguard/proton.conf` and `/etc/usque/config.json` hold private keys (`600 root:root` / `640 root:usque`, never printed, never read by agents).
- `/etc/mihomo/config.yaml` is the only rendered secret file (`600`), produced by a Manager-run render.
- Rotating a leaked Proton config means generating a new one in the Proton panel and re-running the install.
- Hands never `git add/commit/push`; the Manager pushes after reviewing `git status`.
- Rollback: `sudo systemctl disable --now mihomo.service` returns the host to raw direct egress.
