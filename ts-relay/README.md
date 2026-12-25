# Slice: ts-relay

TLS SNI relay for `*.tailscale.com` plus the phone-side Tailscale Mihomo client config.

## Duties

- `ts-sni-relay.py` + `ts-sni-relay.service` + `install.sh`: hardened dual-stack SNI relay on `:443` running as unprivileged user `ts-relay` (`CAP_NET_BIND_SERVICE`, no TLS termination, strict `*.tailscale.com` validation; reply-path routing owned by Mihomo `SRC-PORT,443,via-physical`, ADR-003).
- `clients/mihomo-tailscale.yaml`: phone-side Mihomo config routing foreign traffic via the Tailscale exit-node, rejecting Persian and global ads via `Chocolate4U/Iran-clash-rules` `category-ads-all` ahead of Iranian direct rules (ADR-006), and bypassing Iranian traffic through outbound `direct` (`ip-version: dual`). Foreign DNS uses Cloudflare DoH through `#tailscale` (ADR-005); Iranian and direct DNS use encrypted `https://free.shecan.ir/dns-query#direct` with `tun.dns-hijack` trapping app port-53 leaks (ADR-007).
- `clients/mihomo-tailscale.service` + `clients/install-client-service.sh`: optional systemd unit/installer for running that client config on a Linux host (repo-only; not for the exit-node host or phones).
- `SETUP.md`: reproducible setup guide for the relay, phone hosts (`bindhosts`), and client config.

## Files

- `ts-sni-relay.py` — dual-stack SNI relay (Python stdlib only, connection cap 256, timeouts).
- `ts-sni-relay.service` — hardened systemd unit (`User=ts-relay`, `ProtectSystem=strict`, `CAP_NET_BIND_SERVICE`).
- `install.sh` — root install: creates `ts-relay` user, removes retired `/usr/local/bin/ts-relay-net.sh`, installs unit + script, allows `443/tcp`, runs allow/drop self-tests.
- `clients/mihomo-tailscale.yaml` — Tailscale client (`auth-key` placeholder; state dir never in repo).
- `clients/mihomo-tailscale.service` — client systemd unit (`SKIP_SYSTEM_IPV6_CHECK=1`, `Conflicts=mihomo.service`).
- `clients/install-client-service.sh` — root install to `/etc/mihomo-client`: keeps an existing config/secrets, refuses the auth-key placeholder, validates with `mihomo -t`, validate-only unless `ENABLE_MIHOMO_CLIENT=1`.
- `clients/ruleset/.gitkeep` — rule-provider cache dir (downloaded at runtime, never committed).
- `SETUP.md` — setup guide (this layout).
- `DECISIONS.md` — ADR-001 import, ADR-002 scope split, ADR-003 unprivileged relay hardening & Xray cleanup, ADR-004 optional Linux client service, ADR-005 dual-stack client DNS, ADR-006 client ad-blocking verification, ADR-007 client anti-DNS-hijack hardening.

## Key Risks & Invariants

- Reply-path routing for `:443` is owned by Mihomo (`SRC-PORT,443,via-physical` after `100.64.0.0/10,via-tailscale`), never iptables fwmarks (ADR-003).
- Secrets stay placeholders in repo: Tailscale `auth-key` placeholder (`tskey-auth-xxxx`); tailscale `*.state` / `profile-data/` / `key.pem` never enter the repo.
- The client unit is mutually exclusive with the exit-node unit (`Conflicts=mihomo.service`); never run both full-tunnel instances on one host.
- Live relay state (root-owned, not in repo): `/usr/local/bin/ts-sni-relay.py`, `/etc/systemd/system/ts-sni-relay.service`.
