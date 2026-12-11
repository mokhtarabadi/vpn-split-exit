# Split exit: Proton (Google/Spotify) + WARP (rest)

Host split-tunnel exit node. Verified working 2026-12-09 (ALL-CHECKS-PASSED
from `probe-split.sh`, run as root).

## Traffic map

| Traffic            | Path                              | Proof (2026-12-09)               |
| ------------------ | --------------------------------- | -------------------------------- |
| Google v4+v6       | `proton` (WireGuard, US-FREE#108, 16+14 CIDRs) | routes via proton; 204 on generate_204 v4+v6 |
| Everything else v4 | `tun0` (usque nativetun, personal WARP/MASQUE) | 104.28.211.192, CDG/FR, warp=on |
| Everything else v6 | `tun0`                            | IPv6 CDG/FR, warp=on             |
| Spotify            | `tun0` (WARP) — tried Proton CIDRs, removed: no official feed, live traffic is Fastly/Akamai/GCP and missed the legacy list | measured per-endpoint, see below |
| cloudflared tunnel | `tun0` (WARP) — Cloudflare edge over WARP is on-net and healthy; service active, edge connection present | `systemctl is-active cloudflared` + established :443 to edge |
| SSH / control      | `ens3` pinned (gateway, WARP+Proton endpoints, established SSH peers pinned before the default flip) + `ssh-link.sh` reply-path mark (sport 22 → table 101) for new/roaming peers | session survived cutover |

Exit IPs change over time; the table records one observation, not a contract.
Tailscale exit-node peers inherit this table (the exit node forwards with the
host routing table), so a peer using this host as exit node gets Google-US +
rest-WARP too. SSH to the host stays on `ens3` (endpoint + peer pins installed
before the default flip; this session survived the cutover).

## Files

| File | Role |
| ---- | ---- |
| `usque-nativetun.service` | systemd unit: `usque --config /etc/usque/config.json nativetun --on-connect/--on-disconnect ... --always-reconnect` |
| `usque-up.sh` | connect hook: pins gw + WARP/Proton endpoints + SSH peers via ens3, then flips default v4+v6 to the TUN, re-asserts Proton specifics |
| `usque/ssh-link.sh` | reply-path policy route for ALL inbound SSH (sport 22 → table 101 via gw): covers new/roaming peer IPs that step-3 pins miss; idempotent |
| `usque/usque-ssh-link.service` | oneshot unit running `ssh-link.sh` (reboot-safe); install: copy both files, `daemon-reload`, `enable --now` |
| `usque-down.sh` | disconnect hook: restores the ens3 default from `/run/usque-gw` |
| `install-root.sh` | one-shot root bootstrap (steps 1-5; re-runnable) |
| `finish-root.sh` | root repair loop: hook log, tailscale install, default-route re-cut, probe |
| `probe-split.sh` | verification: routes, interface-bound egress, handshake, units |
| `run-as-root.sh` | sudo wrapper for non-interactive runs (password via env, never in files) |
| `../staging/usque` | usque v4.2.1 linux_amd64 binary (sha256 verified against release checksums) |

Live state (root-owned, not in repo): `/etc/usque/config.json` (mode 600,
personal WARP identity), `/etc/systemd/system/usque-nativetun.service`,
`/etc/usque/usque-{up,down}.sh` copies.

## Proton side

`../proton/render-config.sh` renders 16 Google v4 + 3 Spotify v4
(best-effort legacy list: 78.31.8.0/21, 193.182.8.0/21, 194.68.28.0/22) +
14 Google v6 CIDRs (from `gstatic.com/ipranges/goog.json`), keeps the
dual-stack inner `Address`, strips `DNS`. Spotify publishes no official
feed; part of its traffic already rides the Google ranges (GCP/CDN).
Verify Spotify with: `getent ahosts ap-gew4.spotify.com` then
`ip route get <ip>` (want `dev proton`).

## Verification

- 2026-12-09 `usque/finish-root.sh` as root: re-rendered Google-only Proton
  (30 CIDRs, zero Spotify leftovers confirmed), restarted tunnel,
  `probe-split.sh` ALL-CHECKS-PASSED (routes, Google 204 v4+v6, WARP trace
  v4+v6 `warp=on`, fresh handshake), cloudflared `active` with edge
  connection present, tailnet peers active over the exit node.
- 2026-12-09 full smoke `usque/smoke-root.sh` as root: SMOKE-ALL-PASSED
  (units active+enabled; logged in with v4+v6; forwarding on; defaults via
  tun0; Google via proton with 204 both families; WARP FR warp=on v4+v6;
  DNS resolves; Proton handshake fresh; usque log clean; SSH alive).
- `tailscale status`: this host logged in and **offers exit node**
  (100.105.220.29). Peer-side test pending (select it as exit node on an
  online peer and confirm Google US + rest FR).
- Note: after `tailscale up`, `/etc/resolv.conf` points at MagicDNS
  (100.100.100.100); host resolution verified working.

## Rollback

- WARP only: `sudo systemctl stop usque-nativetun` (down-hook restores the
  ens3 default; Proton split stays as before).
- Proton only: `sudo bash ../proton/down.sh`.
- Full revert: stop both units; host default is plain ens3 again.
