# mihomo — domain-based routing layer (full-switch)

> Sibling Docs: this README | Decisions: `mihomo/DECISIONS.md`

## Purpose

Domain/SNI-based routing as the only routing brain. Kernel IP routing cannot
express "AI services behind Cloudflare → Proton" without swallowing whole
CDN ranges. Mihomo TUN intercepts host traffic, matches domains (fake-ip
DNS + TLS/QUIC sniffing), and exits through:

- `via-proton` — native userspace WireGuard to Proton (US), keys from
  `/etc/wireguard/proton.conf` at render time.
- `via-warp` — SOCKS5 to the local WARP adapter (`127.0.0.1:40000`), because
  Cloudflare's WARP WireGuard endpoint is unreachable from this host;
  `usque` carries WARP over MASQUE (443/QUIC) (DECISIONS ADR-007).

Mihomo decides every route; the adapter only transports WARP.

## Routing contract

| Traffic | Exit | Mechanism |
|---|---|---|
| AI services (OpenAI/ChatGPT, Anthropic/Claude, Gemini) | Proton US via WireGuard outbound `via-proton` | inline suffixes + RULE-SET providers `openai`, `anthropic`, `google` |
| Google services | Proton | RULE-SET `google` + `GEOIP,google,no-resolve` belt-and-braces |
| Spotify | Proton | inline suffixes + RULE-SET `spotify` |
| SSH :22 replies/control | Physical `ens3` | `SRC-PORT,22` rule (Mihomo owns replies; kernel marks retired) |
| TCP :443 relay replies | Physical `ens3` | `SRC-PORT,443` rule after the `100.64.0.0/10` tailscale rule, so Tailscale-peer 443 replies stay on `tailscale0` |
| Tailscale CGNAT + `*.ts.net` | `tailscale0` | dedicated outbound; exit-node transit is **captured** by TUN and routed by the same rules (ADR-006) |
| Docker containers | via Mihomo rules | bridges in `tun.include-interface`: container egress transits TUN (ADR-008); loopback-bound published ports unaffected |
| Everything else | WARP via SOCKS5 adapter | `MATCH,via-warp` |

`via-proton` is a native `type: wireguard` userspace outbound; `via-warp` is
`type: socks5` pointing at the local WARP adapter (ADR-007). Real keys exist
only in the root-owned `/etc/mihomo/config.yaml` (mode 600) rendered by the
Manager-run render step. Dry-runs are always masked.

## IPv6 (full dual-stack required)

Host physical interface has no global IPv6; tunnels provide it. Mihomo
disables the TUN v6 address at startup when no other interface has v6, so
the complete flag set is mandatory (see DECISIONS ADR-002):

- top-level `ipv6: true`
- `tun.inet6-address: [fdfe:dcba:9876::1/126]`
- unit env `SKIP_SYSTEM_IPV6_CHECK=1`
- `dns.ipv6: true` + `dns.fake-ip-range6: fdfe:dcba:9876::1/64`

## Files

| File | Role |
|---|---|
| `render-mihomo-config.sh` | Generates `/etc/mihomo/config.yaml` from `PROTON_CONF` (dummy fallback is preview-only; real render refuses dummy keys); auto-detects ens3 subnet + Docker bridges + adapter UIDs; `DRY_RUN=1` prints masked config; surfaces `mihomo -t` failure output |
| `usque-warp-socks.service` | WARP transport adapter: `usque socks` (MASQUE) on `127.0.0.1:40000`, runs as user `usque` (ADR-007) |
| `cloudflared-user.conf` | systemd drop-in: runs cloudflared as user `cloudflared` (UID excluded from TUN, ADR-008) |
| `config.example.yaml` | Generated shape (static example, dummy keys only) |
| `install-service.sh` | Root install: Mihomo pinned binary (checksum) + usque adapter built from pinned PR #107 commit (release-binary fallback), render, `-t` validate, unit install, **restarts if already running** |
| `mihomo.service` | systemd unit template (installs to `/etc/systemd/system/mihomo.service`) |
| `probe-mihomo.sh` | Post-enable verification matrix |

## Operations

```bash
# Masked preview (no writes, no root)
DRY_RUN=1 bash mihomo/render-mihomo-config.sh

# One-shot install + validate + restart (idempotent, self-diagnosing)
sudo bash mihomo/install-service.sh

# Verify (adapter must be active; it is started by install-service.sh)
systemctl is-active usque-warp-socks.service mihomo.service
bash mihomo/probe-mihomo.sh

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
- `tun.exclude-uid` lists the `usque` adapter and `cloudflared` UIDs, so their own upstream dials (MASQUE, QUIC to the edge) bypass the TUN instead of looping into the default route (ADR-007/008).
- `via-proton` binds `interface-name: ens3` so endpoint dials bypass the
  TUN table (loop avoidance, ADR-006).
- `route-exclude-address` always contains the physical subnet and Docker
  bridge networks — host→container traffic must never enter the TUN.
- Rule order is priority: physical/Tailscale guards first, AI/Google/
  Spotify next, `MATCH` last.
