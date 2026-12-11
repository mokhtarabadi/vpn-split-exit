# Slice: ts-relay

TLS SNI relay for `*.tailscale.com` plus Mihomo (phone-side) and Xray (server-side) configs.

## Duties

- `ts-sni-relay.py` + `ts-relay-net.sh` + `ts-sni-relay.service` + `install.sh`: SNI relay on forwarder port 443 (no TLS termination, `*.tailscale.com` only, reply-path via table 100 / mark `0x1`).
- `clients/`: phone-side Mihomo configs (`mihomo-client.yaml` Hysteria2, `mihomo-tailscale.yaml` Tailscale exit-node).
- `server/`: Xray Hysteria2 server config + systemd unit.
- `SETUP.md`: full server/client setup with this layout's paths.

## Files

- `ts-sni-relay.py` — the relay (Python stdlib only).
- `ts-relay-net.sh` — firewall + reply-path routing (idempotent; port 443 only).
- `ts-sni-relay.service` — systemd unit (runs net.sh in `ExecStartPre`).
- `install.sh` — install: copy files + net.sh + enable/start + self-test (drops legacy multiport rule).
- `clients/mihomo-client.yaml` — Hysteria2 client (Hy2 password is `CHANGEME_HY2_PASSWORD` placeholder).
- `clients/mihomo-tailscale.yaml` — Tailscale client (`auth-key` placeholder; state dir never in repo).
- `clients/ruleset/.gitkeep` — rule-provider cache dir (downloaded at runtime, never committed).
- `server/config.json` — Xray Hysteria2 server (auth is `CHANGEME_HY2_PASSWORD` placeholder).
- `server/xray.service` — Xray systemd unit.
- `SETUP.md` — setup guide (this layout).
- `DECISIONS.md` — ADR-001 import, ADR-002 scope split 22/443.

## Key Risks & Invariants

- SSH (:22) is NOT handled here — it lives in `../usque/ssh-link.sh` (table 101 / mark `0x2`); no cross-coupling by design.
- Secrets stay placeholders in repo: Hy2 password `CHANGEME_HY2_PASSWORD`, Tailscale `auth-key` placeholder; tailscale `*.state` / `profile-data/` / `key.pem` never enter the repo.
- Live relay state (root-owned, not in repo): `/usr/local/bin/ts-sni-relay.py`, `/usr/local/bin/ts-relay-net.sh`, `/etc/systemd/system/ts-sni-relay.service`.
