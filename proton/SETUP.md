# Proton VPN — Google-only split tunnel

A small, self-contained setup that routes **only Google traffic** through a Proton
VPN WireGuard tunnel on a headless Linux host reached over plain SSH.

The reason for a split tunnel here is safety, not preference: this host has no
Tailscale and no console fallback, so a normal Proton config (`AllowedIPs =
0.0.0.0/0`) would replace the default route and drop the SSH session the moment
the tunnel came up. Restricting `AllowedIPs` to Google's address space keeps the
host's own default route intact.

## Files

| File                            | Purpose                                                           |
| ------------------------------- | ----------------------------------------------------------------- |
| `proton.conf`                   | Proton WireGuard download, untouched. **Contains a private key.** |
| `render-config.sh`              | Rewrites it into `/etc/wireguard/proton.conf` (split tunnel).     |
| `up.sh`                         | Manual bring-up: render, then `wg-quick up proton`.               |
| `down.sh`                       | Manual teardown (stops the unit if systemd owns the tunnel).      |
| `status.sh`                     | One-screen state: unit, handshake, routes, reachability.          |
| `probe-egress.sh`               | Proves the exit IP by temporarily tunnelling 1.1.1.1, then reverts. |
| `install-service.sh`            | Installs the systemd drop-in and enables boot persistence.        |
| `systemd/10-split-tunnel.conf.in` | Drop-in template: re-render config before `wg-quick` reads it.  |

## Requirements

- Linux with systemd, `wireguard-tools` installed (`wg`, `wg-quick`), root access.
- A Proton account. The **free** plan allows downloading WireGuard configs.
- No `systemd-resolved` or `NetworkManager` needed; the DNS line is dropped on
  purpose so `wg-quick` never touches `/etc/resolv.conf`.

## Setup on a new machine

1. **Download a config.** In `account.protonvpn.com` → Downloads → WireGuard
   configuration, pick a server and download the `.conf` file. Do not copy the
   text out of a browser window: narrow columns break long lines and produce an
   unusable config (the `[Peer]` header ends up glued to the `DNS` line).

2. **Place it and install the tools.**

   ```bash
   sudo apt update && sudo apt install -y wireguard-tools
   scp <file>.conf user@host:~/vpn/proton/proton.conf
   ```

3. **Preview the rewrite** (no root, private key masked):

   ```bash
   DRY_RUN=1 bash ~/vpn/proton/render-config.sh
   ```

4. **Install the service** (renders the config, enables boot start, starts now):

   ```bash
   sudo bash ~/vpn/proton/install-service.sh
   ```

5. **Verify.**

   ```bash
   sudo bash ~/vpn/proton/status.sh
   sudo bash ~/vpn/proton/probe-egress.sh   # exit IP as the internet sees it
   ```

## Daily use

```bash
systemctl status wg-quick@proton        # state
sudo systemctl restart wg-quick@proton  # reconnect
sudo systemctl stop wg-quick@proton     # disconnect (or: sudo bash down.sh)
sudo bash status.sh                     # everything at a glance
```

`up.sh` / `down.sh` still work for a one-off run without systemd, but the unit is
the normal path. `down.sh` stops the unit when systemd owns the tunnel, so the
interface and systemd never disagree.

## How the split tunnel is built

`render-config.sh` reads the Proton download and writes a new config:

- `AllowedIPs` → 16 Google IPv4 ranges (Search, Gstatic, Google APIs, Cloud
  frontends) instead of `0.0.0.0/0`.
- `Address` → `10.2.0.2/32` only (the IPv6 inner address is dropped).
- `DNS` → removed, so `wg-quick` does not rewrite `/etc/resolv.conf`.
- Everything else (keys, `Endpoint`, `PersistentKeepalive`) is passed through
  unchanged.

`wg-quick` then adds one route per Google range via `proton` and leaves the
default route on the physical interface.

### Adding ranges

Edit the `GOOGLE_CIDRS` array in `render-config.sh`, then:

```bash
sudo bash install-service.sh    # re-renders and restarts
```

`up.sh` prints every resolved Google IP next to its route and flags
`WARN not-tunneled` when a hostname resolves outside the list, which is the
quickest way to notice a missing range. `antigravity.google` (`34.111.134.1`) is
deliberately left direct: it only serves the site and the install script.

## Split exit: Proton (Google/Spotify) + WARP (rest) via usque + Tailscale

New layout lives in `../usque/` (staged, needs one root run):

- `usque-nativetun.service` — system unit for `usque nativetun` (personal
  WARP, MASQUE over IPv4 underlay, TUN carries v4+v6). No routes by design;
  routing is installed by the hooks below.
- `usque-up.sh` / `usque-down.sh` — `--on-connect`/`--on-disconnect` hooks.
  Up-hook pins (gateway, WARP endpoint, Proton endpoint, established SSH
  peers) via ens3 FIRST, then flips default v4+v6 through the tunnel and
  re-asserts Proton specifics. Down-hook restores the ens3 default.
- `install-root.sh` — one root bootstrap: installs the staged usque v4.2.1
  binary, registers personal WARP (`--name`, skips if configured), enables
  the unit, re-renders Proton (Google+Spotify, v4+v6) and restarts it, then
  installs Tailscale and advertises the exit node (`--authkey` or manual
  `tailscale up --advertise-exit-node` + admin-console approval).
- `probe-split.sh` — verification: google/spotify routes via proton,
  defaults via the WARP tun, interface-bound egress checks (Proton US via
  ipinfo, WARP via Cloudflare trace), unit states.

`render-config.sh` renders 16 Google v4 + 14 Google v6 CIDRs, keeps the
dual-stack inner `Address`, and still strips `DNS`. Spotify is intentionally
not included (no official feed; measured 2026-12-09: live endpoints are
Fastly/Akamai/GCP and the legacy list missed them) — it rides WARP with
everything else.

Status 2026-12-09: implemented and verified (`../usque/probe-split.sh`
ALL-CHECKS-PASSED as root). Details and rollback in `../usque/README.md`.
Still manual: `sudo tailscale up --advertise-exit-node` (interactive login),
admin-console exit-node approval, peer spot-check.

## Security notes

- `proton.conf` contains the WireGuard private key. Keep it `600`, never commit
  it, and never send it in chat or through a messenger.
- If a config is ever pasted into a terminal, chat, or log, **delete it in the
  Proton panel and generate a new one** — rotation is the only real fix.
- A zip of this folder for reuse should always exclude `proton.conf`; a new
  machine needs its own config anyway.
- Proton free servers are datacenter IPs. Signing a Google account in from one
  can trigger an extra verification step; that is Google's risk engine, not a
  misconfiguration.

## Reuse on another machine

Copy the folder without the config, then follow **Setup** steps 1–5:

```bash
rsync -av --exclude proton.conf ~/vpn/proton/ other-host:~/vpn/proton/
```

If the folder lives somewhere else, `install-service.sh` rewrites the drop-in
path from its own location, so no manual editing is needed.

## Uninstall

```bash
sudo systemctl disable --now wg-quick@proton
sudo rm -rf /etc/systemd/system/wg-quick@proton.service.d
sudo systemctl daemon-reload
sudo rm -f /etc/wireguard/proton.conf
```

## Troubleshooting

| Symptom                                | Cause and fix                                                                 |
| -------------------------------------- | ----------------------------------------------------------------------------- |
| `latest handshake` stays empty         | UDP to the endpoint is blocked. Try another Proton server or a different port. |
| SSH session dies after bringing it up  | A full-tunnel config got used. Run `render-config.sh` again and restart; use console/VNC to recover. |
| Google returns `403` but `404` via tunnel | The direct IP is refused and the tunnel IP is accepted. That is the tunnel working. |
| `AllowedIPs` shows `0.0.0.0/0`         | Someone overwrote `/etc/wireguard/proton.conf`. The drop-in re-renders it on the next unit start; run `install-service.sh` to fix it immediately. |
| Tunnel up, Google still direct         | The hostname resolves outside `GOOGLE_CIDRS`. Check the `WARN not-tunneled` lines and add the range. |
