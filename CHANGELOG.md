# Changelog

## [Unreleased]

### Added

- `mihomo/` slice (full-switch): Mihomo owns routing via `mihomo0` TUN (rule 9000/table 2022) with native WireGuard outbound `via-proton` (from `proton.conf`), `via-warp` over loopback SOCKS5 (`usque` MASQUE adapter, ADR-007/009), plus `direct` outbounds `via-physical` (ens3) and `via-tailscale` (tailscale0).
- `mihomo/render-mihomo-config.sh`: renders `/etc/mihomo/config.yaml` (600) from env-supplied secret files with dummy fallbacks; masked `DRY_RUN`; auto-detects ens3 subnet and Docker bridge networks; self-diagnosing `mihomo -t` failure output.
- `mihomo/provision-warp.sh`: pinned `wgcf` v2.3.1 (sha256 verified), registers WARP, derives `Reserved` bytes (profile field or `device_id` first three bytes), writes `/etc/mihomo/warp-profile.conf` (600). Created then deleted as leftover per ADR-007 + ADR-008.
- `mihomo/install-service.sh`: pinned mihomo v1.19.34 (checksum), render under sudo, `-t` validation, unit install, restarts if already running.
- `mihomo/mihomo.service`: `SKIP_SYSTEM_IPV6_CHECK=1`, `ExecStartPre` config test, no kernel-tunnel `After/Wants`.
- `mihomo/probe-mihomo.sh`: full verification matrix (TUN + v6 address, rule 9000, default WARP trace, AI/Google/Spotify `via-proton` chains, IPv6, listeners, Tailscale, Docker).
- `mihomo/install-service.sh` builds the WARP adapter from pinned usque PR #107 (UDP ASSOCIATE fix for upstream issue #105; release binary remains as fallback, ADR-009).
- Full IPv6: top-level `ipv6`, `tun.inet6-address`, `dns.ipv6`, `fake-ip-range6`, WireGuard `ipv6` fields, `SKIP_SYSTEM_IPV6_CHECK=1`.
- Inbound reply pins: `SRC-PORT` rules for `22` and `443`, with `100.64.0.0/10` kept above the 443 rule so Tailscale-peer replies exit `tailscale0`.
- Governance baseline: `AGENTS.md`, `docs/conventions.md`, project `opencode.json` (ZAC deny set), root `README.md`, slice `README`/`DECISIONS` pointers.
- Safe-public-repo prep: `.gitignore` covering `proton/proton.conf`, secrets, binaries, zips, runtime state; `proton/proton.conf.example` redacted template.
- SSH reply-path fix: `usque/ssh-link.sh` + `usque/usque-ssh-link.service` (sport-22 mark `0x2` → table 101 via physical gateway; covers new/roaming peer IPs that on-connect peer pins miss; ADR-003).
- ts-relay slice: `ts-relay/` SNI relay (443-only, table 100/mark `0x1`) + `clients/` Mihomo yamls + `server/` Xray Hysteria2 (secrets as placeholders, ADR-001/002).
- ts-relay docs: `SETUP.md` notes `SKIP_SYSTEM_IPV6_CHECK=1` for clients on v6-less LANs (forces TUN v6 + AAAA via the v6-capable exit node).
- ts-relay docs: `SETUP.md` names the bindhosts module for phone hosts entries (custom rules only, force-reset recovery).
- Governance audit: `.gitignore` covers `.opencode/goal-gc.log`; `docs/conventions.md` gains Task-Number Reference Discipline.
- `staging/checksums.txt`: pinned entry for mihomo v1.19.34.

- Live cutover (2026-12-12): `via-warp` switched to a loopback SOCKS5 adapter (`usque socks`, MASQUE/443) run as system user `usque`; `tun.exclude-uid` excludes that UID, `/etc/usque` 750 and `config.json` 640 root:usque, `mihomo.service` ordered after the adapter (ADR-007).
- `mihomo/install-service.sh` skips the binary download when the pinned version is already installed (a live TUN captured the download otherwise) and starts the WARP adapter.
- `mihomo/probe-mihomo.sh`: per-domain exit proof via Cloudflare trace on the AI hosts (asserts a US exit), adapter liveness check, corrected TUN IPv6 check.
- Task 06 (`ts-relay/` hardening): dual-stack unprivileged `ts-sni-relay.py` (`ts-relay` user, `CAP_NET_BIND_SERVICE`, strict RFC `*.tailscale.com` regex, `MAX_CONNS=256`, idle/handshake timeouts, live DNS permitting Mihomo fake-IP ranges).
- Task 06 (`mihomo/probe-mihomo.sh`): expanded verification matrix with word-boundary `exclude-uid`, `via-warp` `Masque` type check, non-port-53 UDP/123 SNTP round-trip probes over `via-warp` and `via-proton` + fail-closed journal check, `cloudflared` readiness check, and `ts-sni-relay` allow/drop/non-TLS EOF checks.
- Task 08 (`mihomo/` free-US exit, ADR-012): optional `free-us` proxy-provider + `via-free-us` url-test group (all subscription nodes with override.skip-cert-verify: false and provider health-check) carrying the `category-porn` RULE-SET and BitTorrent signals (`DOMAIN-KEYWORD,torrent`, `DST-PORT,6881-6889`) before `MATCH`; gated by `FREE_US_ENABLED` (default on) / `FREE_US_URL` in the renderer, mirrored in `config.example.yaml`, asserted in `probe-mihomo.sh`.
- Task 09 (`mihomo/` porn routing gap, ADR-013): explicit `DOMAIN-SUFFIX` overrides for sites missing from the `category-porn` set (`onlyfans.com`, `fansly.com`, `fux.com`) routed via `via-free-us`; documented ECH/DoH sniffing limits (ECH unsniffable → WARP by design; DoH alone does not break routing when SNI is present).
- Task 10 (`mihomo/` free exit, ADR-014): renamed `free-us` / `via-free-us` to `free-nl` / `via-free-nl` and pointed the provider at `output/country/NL/clash-0001.yaml` with no type filter (ss, vless, vmess, trojan, hysteria2). `FREE_NL_ENABLED` / `FREE_NL_URL` replace the US env gates. The renderer rejects the retired `FREE_US_*` variables and rejects a `FREE_NL_URL` that is not a plain http(s) URL. Install deletes `/etc/mihomo/providers/free-us.yaml` after `mihomo` restarts or starts and is active, or when `mihomo` is confirmed inactive. The probe requires HTTP 404 for a disabled `via-free-nl` group and fails if the retired US group, provider, or cache remains. Proton WireGuard and WARP MASQUE are unchanged.

- IPv6 hardening (ADR-015): `mihomo/ipv6-forwarding.conf` installed to `/etc/sysctl.d/90-mihomo-ipv6-forwarding.conf` for Tailscale exit-node v6 transit; `IP-CIDR6` guards for the Tailscale ULA and private v6 in the renderer/example; probe assertions for `ip -6 rule 9000`, the table-2022 v6 default route, forwarding, a US IPv6 AI exit, and a v6-only WARP egress.

- `ts-relay/clients/`: optional systemd unit + installer for running the Tailscale client config on a Linux host (`mihomo-tailscale.service`, `install-client-service.sh`; repo-only, validate-only by default, conflicts with the exit-node unit).
- Task 11 (`mihomo/` and `ts-relay/` ad blocking, server ADR-018 / client ADR-006): added `MetaCubeX/meta-rules-dat` `category-ads-all.mrs` rule-provider and `RULE-SET,category-ads-all,REJECT` to `mihomo/render-mihomo-config.sh` (placed after physical/Tailscale/private guards and before AI/Google/Spotify, gated by `ADS_BLOCK_ENABLED`, default `1`), mirrored in `mihomo/config.example.yaml`, added `/providers/rules` and live `doubleclick.net` reject checks to `mihomo/probe-mihomo.sh`, confirmed `Chocolate4U/Iran-clash-rules` `category-ads-all` ahead of `ir`/`ircidr` in `ts-relay/clients/mihomo-tailscale.yaml`, and synced slice docs.
- Task 12 (`mihomo/` routing presets, ADR-019): added `PRESET=full|proton|warp|split` (default `full`) across `mihomo/render-mihomo-config.sh`, `mihomo/install-service.sh`, and `mihomo/probe-mihomo.sh` with preset-scoped outbounds and credential checks, coupled `sniffer`/`disable-qtype-65` toggling, preserved 100% IPv6 + 11 infrastructure guards + `ADR-011` DoH DNS across all presets, and synced docs.

### Changed

- Architecture: kernel WireGuard tunnels retired on the host (raw direct pre-step); one Mihomo userspace process now performs all routing, including Tailscale exit-node transit.
- Container traffic captured by Mihomo (`tun.include-interface: [lo, <bridges>]`, `auto-redirect: false`, stack stays `mips`); `cloudflared` runs as a dedicated system user excluded from the TUN (ADR-008).
- `mihomo/DECISIONS.md` ADR-005 (full switch, secret assignment) and ADR-006 (transit capture, Docker bridge exclusion, WireGuard endpoint binding).
- `README.md` rewritten for Mihomo-as-decision-maker with the `usque` MASQUE adapter; `AGENTS.md` slice list updated to add `mihomo/` and remove retired `proton/` and `usque/` slices.
- Audit & harden (Task 04): fixed `default via` parsing in `usque/usque-up.sh`, installed `ssh-link.sh` + `usque-ssh-link.service` via `usque/install-root.sh` using `/etc/usque/ssh-link.sh`, enforced `set -euo pipefail` across all `*.sh`, consolidated `probe-split.sh` checks, removed duplicate `ts-relay-net.sh` call in `ts-relay/install.sh`, and synced `usque/README.md` + `usque/DECISIONS.md` (ADR-004).
- Task 06 (native Mihomo WARP cutover): `via-warp` switched from `usque-warp-socks` SOCKS5 adapter to Mihomo's native `type: masque` outbound (`mihomo/render-mihomo-config.sh` parses `/etc/usque/config.json`, `ADR-010`), eliminating SOCKS5 UDP ASSOCIATE warnings and the PR #107 Go build chain.
- Task 06 (`ts-relay/clients/mihomo-tailscale.yaml`): collapsed `192.200.0.101/32..109/32` into `192.200.0.0/24` and routed `+.tailscale.com` DNS to direct Iranian UDP servers to prevent `ts://tailscale` bootstrap deadlocks (`ADR-003`).
- Task 06 docs sync: updated `mihomo/`, `ts-relay/`, `README.md`, and `AGENTS.md` to match the single-process Mihomo + unprivileged `ts-sni-relay` topology.
- Task 07 (`mihomo/` DNS): switched server DNS from `fake-ip` to `redir-host` with Cloudflare DoH (`1.1.1.1`/`1.0.0.1`) and `cache-algorithm: arc` (`ADR-011`), unblocking SSRF-guarded tools like `blowsh`; added real public IPv4/IPv6 DNS assertions to `mihomo/probe-mihomo.sh`.

- `ts-relay/clients/mihomo-tailscale.yaml`: DNS listener moved from `0.0.0.0:1053` to dual-stack `[::]:1053`, `ip-version: dual` made explicit on the Tailscale outbound, and the IPv6 note now names the Android app toggle / `SKIP_SYSTEM_IPV6_CHECK=1` requirement.

- IPv6 preference (ADR-016): `ip-version: ipv6-prefer` on every outbound we control (client `tailscale`; server `via-proton`, `via-warp`, `via-physical`, `via-tailscale`, and the `free-nl` provider override); `dual` races families and usually picks IPv4. The probe now asserts that the AI and default egress report IPv6 without forcing `curl -6`.
- Dual-stack dial (ADR-017): those same outbounds use `ip-version: dual`. Full IPv6 support stays on. The probe still requires forced IPv6 egress, and a plain request may report IPv4 or IPv6.
- Client DNS and direct path (`ts-relay/` ADR-005): foreign lookups use Cloudflare DoH over IPv4 and IPv6 through `#tailscale`; Iranian bootstrap and DIRECT lookups stay on the Iranian UDP resolvers; `rule-set:ir` returns real addresses; client direct rules use outbound `direct` with `ip-version: dual`. Server and client DNS set `ipv6-timeout: 300` so AAAA is not dropped after the default 100ms wait.
- Task 13 (`mihomo/` and `ts-relay/` DNS speed & anti-hijack, server ADR-020 / client ADR-007): switched server Mihomo DNS lists in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` to plain UDP `1.1.1.1`/`1.0.0.1`/`8.8.8.8` (retaining `redir-host`, `arc`, and full IPv6), added `_dns_check` public-IP validation and `dig` ms timing readout to `mihomo/probe-mihomo.sh`, hardened `ts-relay/clients/mihomo-tailscale.yaml` with encrypted `https://free.shecan.ir/dns-query#direct` for direct/IR/Tailscale bootstrap while keeping `tun.dns-hijack` as local anti-leak protection, removed four dead Electro DNS bypass entries (`78.157.42.100/101`), and synced slice docs.
- Task 14 (`mihomo/` tunnel-aligned server DNS, ADR-021): routed server `dns.nameserver` through each preset's active exit (`#via-proton` for `proton`, `#via-warp` for `warp`/`split`/`full`), added `#via-proton` `nameserver-policy` entries for AI/Google/Spotify in `full` and `split`, removed `8.8.8.8` (eliminating Google Belgium DNS mismatch), kept direct `[1.1.1.1, 1.0.0.1]` bootstrap and full dual-stack IPv4+IPv6 across all presets, added `_dns_tunnel_check` to `mihomo/probe-mihomo.sh`, and synced docs.

### Removed

- Host-side legacy: `wg-quick@proton` drop-in and unit enablement, `usque-nativetun`, `usque-ssh-link`, `/usr/local/bin/usque`, `ssh-link.sh`, `ts-relay-net.sh`, `/etc/usque` hook scripts, custom fwmark rules `0x1`→100 and `0x2`→101, tables 100/101. Secrets (`proton.conf`, usque `config.json`) retained.
- Repository legacy: `proton/` and `usque/` slices and `mihomo/provision-warp.sh` deleted; host `warp-profile.conf`, `wgcf` binary and `/root/wgcf-provision` removed (WARP WireGuard path proven unreachable, ADR-007/008).
- Obsolete one-off/redundant scripts: `usque/finish-root.sh`, `usque/run-as-root.sh`, and `usque/smoke-root.sh` (checks merged into `usque/probe-split.sh`).
- Task 06 (`usque-warp-socks` retirement): retired `mihomo/usque-warp-socks.service`, `/etc/systemd/system/usque-warp-socks.service`, `/usr/local/bin/usque`, and `/usr/local/bin/.usque-pr-sha` in favor of native Mihomo `type: masque`.
- Task 06 (legacy Xray & `.gitignore` cleanup): deleted `ts-relay/server/config.json`, `ts-relay/server/xray.service`, `ts-relay/clients/mihomo-client.yaml`, `ts-relay/ts-relay-net.sh`, and dead `proton/*` `.gitignore` lines.
