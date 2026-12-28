# mihomo — domain-based routing layer (full-switch)

> Sibling Docs: this README | Decisions: `mihomo/DECISIONS.md`

## Purpose

Domain/SNI-based routing as the only routing brain. Kernel IP routing cannot
express "AI services behind Cloudflare → Proton" without swallowing whole
CDN ranges. Mihomo TUN intercepts host traffic, matches domains (redir-host
real-IP DNS over tunnel-aligned UDP 1.1.1.1/1.0.0.1 (ADR-021) + local listener `198.19.0.1:53` for VPS `tailscaled` exit-node DNS (ADR-022) + TLS/QUIC/HTTP sniffing), and exits through:

- `via-proton` — native userspace WireGuard to Proton (US), keys from
  `/etc/wireguard/proton.conf` at render time.
- `via-warp` — native Mihomo `type: masque` outbound (443/QUIC), credentials
  from `/etc/usque/config.json` at render time (DECISIONS ADR-010).
- `via-free-nl` — optional third exit (ADR-014): `url-test` group over the
  `free-nl` proxy-provider (Netherlands clash subscription, every proxy type in that file, `override.skip-cert-verify: false`, provider health-check). Carries the porn category and BitTorrent signals. Disabled with
  `FREE_NL_ENABLED=0` at render time. `FREE_US_ENABLED` and `FREE_US_URL` are rejected. `FREE_NL_URL` must be an http(s) URL with no whitespace, quotes, `#`, or backslashes. The retired US cache is deleted after `mihomo` restarts or starts cleanly, or immediately when `mihomo` is confirmed inactive.

Mihomo decides every route and transports both tunnels in one process.

## Routing contract

| Traffic | Exit | Mechanism |
|---|---|---|
| Ads & trackers | REJECT (immediate) | RULE-SET provider selected by `ADS_CATEGORY` (default `category-ads-all`; alternatives `category-ads`, `category-ads-and-telemetry`, `category-ads-ir`) from MetaCubeX .mrs, after physical/Tailscale/private guards and before AI/Google/Spotify/Grok/xAI; disable with ADS_BLOCK_ENABLED=0 (ADR-018/Task 18) |
| AI services (OpenAI/ChatGPT, Anthropic/Claude, Gemini, Grok/xAI) | Proton US via WireGuard outbound `via-proton` | inline suffixes + RULE-SET providers `openai`, `anthropic`, `xai`, `google`; `x.com` and `twitter.com` stay on `via-warp` (ADR-023) |
| Google services | Proton | RULE-SET `google` + `GEOIP,google,no-resolve` belt-and-braces |
| Spotify | Proton | inline suffixes + RULE-SET `spotify` |
| SSH :22 replies/control | Physical `ens3` | `SRC-PORT,22` rule (Mihomo owns replies; kernel marks retired) |
| TCP :443 relay replies | Physical `ens3` | `SRC-PORT,443` rule after the `100.64.0.0/10` tailscale rule, so Tailscale-peer 443 replies stay on `tailscale0` |
| Tailscale CGNAT + `*.ts.net` | `tailscale0` | dedicated outbound; exit-node transit is **captured** by TUN and routed by the same rules (ADR-006) |
| Docker containers | via Mihomo rules | bridges in `tun.include-interface`: container egress transits TUN (ADR-008); loopback-bound published ports unaffected |
| Porn category + BitTorrent signals | Free NL via `via-free-nl` url-test group | RULE-SETs selected by `FREE_NL_CATEGORIES` (default `category-porn`; optional `category-pt`, `category-public-tracker`, `category-proxy-tunnels`, `category-vpnservices`, `category-cryptocurrency`, `category-betting-ru`) plus explicit `DOMAIN-SUFFIX` overrides for sites missing from the set (`onlyfans.com`, `fansly.com`, `fux.com`); `DOMAIN-KEYWORD,torrent`; `DST-PORT,6881-6889` (tracker/keyword/port signals only — peer traffic on randomized ports is not matched, ADR-012/014). ECH-encrypted SNI cannot be sniffed by mihomo and falls to `MATCH` (WARP); DoH alone does not break routing when SNI is present |
| Everything else | WARP via native MASQUE | `MATCH,via-warp` |

Both `via-proton` (`type: wireguard`) and `via-warp` (`type: masque`) run
natively inside Mihomo (ADR-010). The optional `via-free-nl` exit is a
proxy-provider (`free-nl`, cached at `./providers/free-nl.yaml` under the
Mihomo working directory) fronted by a url-test group; its nodes are
third-party free endpoints, so routed traffic exposes metadata to those
operators (ADR-012). Real keys exist only in the root-owned
`/etc/mihomo/config.yaml` (mode 600) rendered by the Manager-run render step.
Dry-runs are always masked.

## Presets (ADR-019)

`PRESET=full|proton|warp|split` (default `full`) selects the server routing shape. `ADR-021` tunnel-aligned UDP DNS (`redir-host` + ARC) and full dual-stack IPv4+IPv6 stay active on every preset.

| Preset | Outbounds | Split rules | `ADS_BLOCK_ENABLED` default | Sniffer | DNS |
|---|---|---|---|---|---|
| `full` (default) | `via-proton`, `via-warp`, `via-free-nl` | ads `REJECT`, AI/Google/Spotify/Grok/xAI → `via-proton`, porn/torrent → `via-free-nl`, `MATCH,via-warp` | `1` | on | `#via-warp` + split `#via-proton` (ADR-021) |
| `proton` | `via-proton` | none (`MATCH,via-proton`) | `0` (opt-in `1`) | off unless ads `1` | `#via-proton` (ADR-021) |
| `warp` | `via-warp` | none (`MATCH,via-warp`) | `0` (opt-in `1`) | off unless ads `1` | `#via-warp` (ADR-021) |
| `split` | `via-proton`, `via-warp` | ads `REJECT`, AI/Google/Spotify/Grok/xAI → `via-proton`, `MATCH,via-warp` (no Free-NL) | `1` | on | `#via-warp` + split `#via-proton` (ADR-021) |

Every preset keeps the 11 infrastructure guards, Docker bridge capture, and `cloudflared` UID exclusion.

## IPv6 (full dual-stack required)

Host physical interface has no global IPv6; tunnels provide it. Mihomo
disables the TUN v6 address at startup when no other interface has v6, so
the complete flag set is mandatory (see DECISIONS ADR-002 and ADR-011):

- top-level `ipv6: true`
- `tun.inet6-address: [fdfe:dcba:9876::1/126]`
- unit env `SKIP_SYSTEM_IPV6_CHECK=1`
- `dns.ipv6: true` and `dns.ipv6-timeout: 300` (`enhanced-mode: redir-host`); A and AAAA are both requested, and the combined lookup waits 300ms for AAAA
- kernel `net.ipv6.conf.all.forwarding=1` via `mihomo/ipv6-forwarding.conf`
  installed to `/etc/sysctl.d/90-mihomo-ipv6-forwarding.conf` (exit-node
  transit; Tailscale's own exit-node setup requires it, ADR-015)
- IPv6 mirror guards in `rules`: Tailscale ULA `fd7a:115c:a1e0::/48` exits
  `via-tailscale` before `SRC-PORT,443`; `::1/128`, `fe80::/10`, and
  `fc00::/7` exit `via-physical`
- `ip-version: dual` on every outbound we control (`via-proton`,
  `via-warp`, `via-physical`, `via-tailscale`, the `free-nl` provider
  override, and the client's `tailscale` outbound). Both families stay
  available. The dial race picks the path. IPv6-only destinations still
  use IPv6, and the probe still requires `curl -6` to succeed (ADR-017).

## Files

| File | Role |
|---|---|
| `render-mihomo-config.sh` | Generates `/etc/mihomo/config.yaml` from `PROTON_CONF` and `USQUE_CONF` (dummy fallback is preview-only; real render refuses dummy keys); auto-detects ens3 subnet + Docker bridges + `cloudflared` UID; `DRY_RUN=1` prints masked config; surfaces `mihomo -t` failure output |
| `cloudflared-user.conf` | systemd drop-in: runs cloudflared as user `cloudflared` (UID excluded from TUN, ADR-008) |
| `config.example.yaml` | Generated shape (static example, dummy keys only) |
| `install-service.sh` | Root install: Mihomo pinned binary (checksum), render, `-t` validate, installs `tailscale-dns-hook.sh` to `/usr/local/libexec/mihomo-tailscale-dns.sh` (ADR-022), unit install, retires legacy `usque-warp-socks.service`, **restarts if already running** |
| `tailscale-dns-hook.sh` | Systemd lifecycle hook (`prepare`/`enable`/`disable`, ADR-022): binds `198.19.0.1/32` on `lo`, backs up original `/etc/resolv.pre-tailscale-backup.conf` to `/etc/mihomo/resolv.pre-tailscale.orig`, points VPS `tailscaled` exclusively to `198.19.0.1`, restores on stop |
| `ipv6-forwarding.conf` | sysctl.d sidecar: `net.ipv6.conf.all.forwarding=1` for Tailscale exit-node IPv6 transit (ADR-015) |
| `mihomo.service` | systemd unit template (installs to `/etc/systemd/system/mihomo.service`) |
| `probe-mihomo.sh` | Post-enable verification matrix (TUN, Proton, native MASQUE, UDP, `cloudflared`, `ts-sni-relay`) |

## Operations

```bash
# Masked preview (no writes, no root)
DRY_RUN=1 bash mihomo/render-mihomo-config.sh
DRY_RUN=1 PRESET=proton bash mihomo/render-mihomo-config.sh

# One-shot install + validate + restart (idempotent, self-diagnosing)
sudo bash mihomo/install-service.sh
sudo PRESET=proton bash mihomo/install-service.sh

# Verify
systemctl is-active mihomo.service
bash mihomo/probe-mihomo.sh
PRESET=proton bash mihomo/probe-mihomo.sh

# Rollback -> raw direct egress
sudo systemctl disable --now mihomo.service
```

## Invariants (do not change casually)

- `tun.strict-route` stays **false** — official docs warn strict routing on
  Linux prevents access from other hosts (SSH lockout).
- `tun.include-interface` lists `lo` plus the Docker bridges (auto-detected
  at render) with `auto-redirect: false`, so container transit is routed
  into the TUN and handled by the same rules (ADR-008). `tailscale0` is
  captured the same way (ADR-006).
- `tun.exclude-uid` lists the `cloudflared` UID, so its upstream QUIC dials to the edge bypass the TUN instead of looping into the default outbound (ADR-008/010).
- `via-proton` and `via-warp` both bind `interface-name: ens3` so endpoint dials bypass the
  TUN table (loop avoidance, ADR-006/010).
- `route-exclude-address` always contains the physical subnet and Docker
  bridge networks — host→container traffic must never enter the TUN.
- Rule order is priority: physical/Tailscale/private guards first, the selected ads category (`ADS_CATEGORY`, default `category-ads-all`) REJECT second, AI/Google/Spotify/Grok/xAI third, free-NL category/torrent signals fourth, MATCH last.
- IPv6 guards mirror the IPv4 ones: the Tailscale ULA rule sits before
  `SRC-PORT,443`, and private/link-local v6 exits `via-physical`.
