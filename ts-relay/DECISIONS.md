# Architectural Decisions: ts-relay

## [2026-12-11] ADR-001: Import relay/mihomo/xray as ts-relay slice

- **Context:** Phone-side Mihomo configs, Xray Hysteria2 server config, and the SNI relay lived outside the repo (session zip + /tmp). The repo needed one governed home for them with sanitized secrets and English-only docs.
- **Decision:** New `ts-relay/` slice: relay files at slice root, phone configs in `ts-relay/clients/`, Xray files in `ts-relay/server/`, `SETUP.md` rewritten to these paths, `DECISIONS.md` baseline here. Shell scripts normalized to `set -euo pipefail` (DSP) and carry the one-line sibling-docs pointer.
- **Consequences:** One import path for relay+mihomo+xray; `SETUP.md` is the only setup doc for this slice.
- **Rollback:** Delete `ts-relay/`; live services untouched (no root run during import).

## [2026-12-11] ADR-002: Scope split port 22 vs 443

- **Context:** Server default route points into a tunnel, so inbound replies need policy routing. SSH (:22) and the SNI relay (:443) had been covered by one legacy multiport mark rule, coupling two unrelated concerns.
- **Decision:** Strict split: `ts-relay/ts-relay-net.sh` owns ONLY port 443 (mark `0x1` / table 100); `usque/ssh-link.sh` owns ONLY port 22 (mark `0x2` / table 101). `install.sh` deletes the legacy multiport (22,443) rule on deploy. Table/mark numbers intentionally differ to avoid cross-slice coupling.
- **Consequences:** Each slice deploys and rolls back independently; deploy order is ssh-link first (port 22 never uncovered), then ts-relay reinstall.
- **Rollback:** Re-add the multiport rule is NOT the rollback; rollback is `systemctl disable --now ts-sni-relay` (relay) and `systemctl disable --now usque-ssh-link` + delete rule 1001/table 101 (SSH), each independent.

## [2026-12-12] ADR-003: Hardened unprivileged dual-stack SNI relay and Xray cleanup

> Note: supersedes ADR-002 (retires `ts-relay-net.sh` and fwmark/table 100).

- **Context:** Mihomo now owns `:22` and `:443` reply-path routing via `SRC-PORT` rules, making `ts-relay-net.sh` (fwmark `0x1` / table 100) obsolete. The legacy Xray Hysteria2 server config (`server/config.json`, `server/xray.service`) and `clients/mihomo-client.yaml` were unused, and `ts-sni-relay.py` ran as root without connection caps, strict RFC label validation, or dual-stack IPv6 support.
- **Decision:**
  - Delete `server/config.json`, `server/xray.service`, `clients/mihomo-client.yaml`, and `ts-relay-net.sh`.
  - Harden `ts-sni-relay.py`: dual-stack `[::]:443` (`socket.create_server` with `dualstack_ipv6=True`), strict RFC `*.tailscale.com` regex, `MAX_CONNS=256`, handshake/upstream/idle timeouts, and live DNS resolution permitting Mihomo fake-IP ranges while rejecting loopback/unspecified/multicast.
  - Run `ts-sni-relay.service` as unprivileged `ts-relay` user with `CAP_NET_BIND_SERVICE`, `NoNewPrivileges=true`, `ProtectSystem=strict`, `ProtectHome=true`, `PrivateTmp=true`.
  - Fix `clients/mihomo-tailscale.yaml` to exclude `192.200.0.0/24` and resolve `+.tailscale.com` via direct Iranian UDP DNS (`178.22.122.100`, `185.51.200.2`) to prevent `ts://tailscale` bootstrap deadlocks.
- **Consequences:** Single-slice Tailscale SNI relay with least-privilege isolation and zero unused Xray artifacts.
- **Rollback:** `sudo systemctl disable --now ts-sni-relay.service`.

## [2026-12-23] ADR-004: Optional systemd unit for the Tailscale client config

- **Context:** `clients/mihomo-tailscale.yaml` was phone-only. Linux users who want the same split-exit client had no governed unit and were left to ad-hoc `mihomo -f` runs: no restart policy, no `SKIP_SYSTEM_IPV6_CHECK=1`, no config validation.
- **Decision:** Add `clients/mihomo-tailscale.service` and `clients/install-client-service.sh`. The unit runs from `/etc/mihomo-client`, sets `SKIP_SYSTEM_IPV6_CHECK=1`, validates via `ExecStartPre=mihomo -t`, and declares `Conflicts=mihomo.service` so a full-tunnel client can never share a host with the exit-node unit. The installer keeps an existing `/etc/mihomo-client/config.yaml` (auth key + tsnet state), refuses the `tskey-auth-xxxx` placeholder, and is validate-only unless `ENABLE_MIHOMO_CLIENT=1`. Nothing is deployed by adding these files to the repo.
- **Consequences:** Linux users get a reproducible client service; the unit is explicitly not for the exit-node host and not for phones (the Android app owns its VpnService). The repo stays the source of truth and no host state changes on checkout.
- **Rollback:** `sudo systemctl disable --now mihomo-tailscale.service` and remove the unit; `/etc/mihomo-client` (config, tsnet state) can be deleted separately.

## [2026-12-24] ADR-005: Dual-stack client DNS and explicit direct outbound

- **Context:** The Tailscale client already had `ipv6: true` and `dns.ipv6: true`, but foreign lookups used Iranian UDP resolvers, and Iranian DIRECT domains received fake-ip answers. Mihomo rejects a proxy named `DIRECT` as a duplicate, and the built-in `DIRECT` outbound is already dual-stack. Combined A/AAAA lookup waits only 100ms for AAAA unless `ipv6-timeout` is set.
- **Decision:** Keep Iranian UDP DNS for bootstrap, `direct-nameserver`, `rule-set:ir`, and `+.tailscale.com`. Send foreign `nameserver` queries to Cloudflare DoH on IPv4 and IPv6 through `#tailscale`. Set `ipv6-timeout: 300` on the client and on the exit-node renderer. Put `rule-set:ir` in `fake-ip-filter`. Route client direct rules through outbound `direct` with `ip-version: dual`.
- **Consequences:** Foreign DNS follows the exit node and can return AAAA. Iranian DIRECT keeps local resolvers and real addresses. A plain connection may use IPv4 or IPv6. The phone must reload this YAML. The exit-node DNS timeout applies after `sudo bash mihomo/install-service.sh`.
- **Rollback:** Restore the previous `nameserver` list and `DIRECT` rule targets, and remove `ipv6-timeout`.

## [2026-12-25] ADR-006: Confirm Chocolate4U category-ads-all client ad blocking ahead of Iranian direct rules

- **Context:** Task 11 audited both server and client ad blocking. Live verification on `2026-12-25` confirmed `Chocolate4U/Iran-clash-rules` (`release` branch, commit `d386e39`, updated `2026-12-24`) is actively maintained and serves `category-ads-all.txt` (104,031 rules, 2.33 MB) plus `category-ads-all.mrs` (929 KB) at HTTP 200. The list covers Iranian ad networks (`+.yektanet.com`, `+.tapsell.ir`, `+.sabavision.com`) alongside global ad/tracker domains with zero collisions against `tailscale.com`, `ts.net`, `194.76.154.73`, `chatgpt.com`, `claude.ai`, `gemini.google.com`, or `open.spotify.com`.
- **Decision:** Keep `Chocolate4U/Iran-clash-rules/release/category-ads-all.txt` in `clients/mihomo-tailscale.yaml` (`format: text`, `proxy: direct`, uniform with sibling `private.txt`, `ir.txt`, and `ircidr.txt`) and preserve `RULE-SET,category-ads-all,REJECT` (line 194) ahead of `RULE-SET,ir,direct` (line 195) and `RULE-SET,ircidr,direct,no-resolve` (line 196). Leave `category-ads-all.mrs` as a documented optional future optimization for lower mobile bandwidth/RAM rather than forcing an immediate phone YAML reload. Server-side ad blocking uses `MetaCubeX/meta-rules-dat` `category-ads-all.mrs` separately (`mihomo/DECISIONS.md` ADR-018).
- **Consequences:** Iranian and global ads are blocked on the client before Iranian direct bypass, `clients/mihomo-tailscale.yaml` remains unchanged (zero forced phone reload; passes non-root `mihomo -t`), and `bindhosts` stays custom-rules-only.
- **Rollback:** Remove the `category-ads-all` rule-provider and `RULE-SET,category-ads-all,REJECT` rule from `clients/mihomo-tailscale.yaml` and reload the config on the client device.

## [2026-12-25] ADR-007: Client anti-DNS-hijack hardening via encrypted Shecan DoH and dead Electro cleanup

- **Context:** Task 13 audited `clients/mihomo-tailscale.yaml` for Iranian ISP DNS hijacking (`10.10.34.x` poisoning on plaintext UDP/53). Foreign DNS was already protected via Cloudflare DoH `#tailscale` and local `tun.dns-hijack`, but `direct-nameserver`, `proxy-server-nameserver`, `rule-set:ir`, and `+.tailscale.com` still sent plaintext UDP/53 to `178.22.122.100` / `185.51.200.2`, exposing Iranian lookups and daily `raw.githubusercontent.com` rule-provider refreshes to ISP interception. Additionally, four dead Electro DNS bypass entries (`78.157.42.100/32`, `78.157.42.101/32`) remained in `route-exclude-address` and `rules:`. Live verification on `2026-12-25` confirmed `403.online`, `radar.game`, `begzar.ir`, and `electrotm.org` DNS endpoints are unresolvable or retired, while `https://free.shecan.ir/dns-query` is live over HTTP/2 with valid TLS (`ssl_verify=0`) and returns RFC 8484 answers matching Cloudflare on `digikala.com`, `shaparak.ir`, and `raw.githubusercontent.com` with zero poisoning or rewrites.
- **Decision:**
  - Keep `tun.dns-hijack: [any:53, tcp://any:53]` active as the mandatory local anti-leak guard trapping plaintext port-53 app queries into Mihomo's encrypted DNS engine (`Brainstorm T4`).
  - Keep `prefer-h3: false` per official Mihomo `respect-rules: true` guidance.
  - Keep `default-nameserver: [178.22.122.100, 185.51.200.2]` as the required IP-only bootstrap for `free.shecan.ir` (TLS certificate verification cryptographically rejects spoofed `10.10.34.x` answers).
  - Switch `proxy-server-nameserver`, `direct-nameserver`, `nameserver-policy["rule-set:ir"]`, and `nameserver-policy["+.tailscale.com"]` exclusively to `'https://free.shecan.ir/dns-query#direct'` (`#direct` prevents cold-boot deadlocks under `respect-rules: true` before `ir.txt` is loaded; `Brainstorm T2/T3`).
  - Remove all four dead Electro DNS lines (`78.157.42.100/32`, `78.157.42.101/32`) from `route-exclude-address` and `rules:`.
- **Consequences:** Zero operational DNS queries leave the phone over plaintext UDP/53, Iranian banks/CDNs keep accurate Iranian PoP answers, and `rule-providers` refreshes stay encrypted over direct egress. If `free.shecan.ir` HTTPS has an outage, Iranian/direct lookups fail closed rather than leaking to ISP UDP/53 while foreign `#tailscale` DoH remains unaffected. The phone must reload `clients/mihomo-tailscale.yaml` (preserving on-device `auth-key`).
- **Rollback:** Restore `[178.22.122.100, 185.51.200.2]` in `clients/mihomo-tailscale.yaml` and reload the config on the phone client.

## [2026-12-28] ADR-008: Client installer key autofill, sysVinit, and rooted Android

- **Context:** `clients/install-client-service.sh` required a manual `sudoedit` of `/etc/mihomo-client/config.yaml` to replace `tskey-auth-xxxx`, only installed a systemd unit, and documented phones as app-only. MX Linux sysVinit editions manage daemons with `service`. Rooted Android can run Mihomo as root with a TUN, which the stock app path does not cover.
- **Decision:** Read gitignored `clients/key.txt` (or `KEY_FILE`) and autofill `auth-key` without printing the secret. Keep an installed config that already has a real key. Detect systemd, sysVinit/`service`, or rooted Android. Install `/etc/systemd/system/mihomo-tailscale.service`, `/etc/init.d/mihomo-tailscale`, or `/data/adb/mihomo-client` plus `/data/adb/service.d/mihomo-tailscale.sh`. Install `control.sh` as a wrapper that bakes platform paths, then execs `mihomo-client-control.sh`. Write a home shortcut `mihomo-tailscale-client.sh` when the home or Android shared-storage path is writable. Stay validate-only unless `ENABLE_MIHOMO_CLIENT=1`. Never run on the exit-node host. Rooted Android install requires `bash`.
- **Consequences:** One installer covers systemd Linux, MX sysVinit, and full-root Android. Real keys stay out of git. Unrooted Android still uses the Mihomo app. Live start remains a Manager root/`su` step. Wrappers quote baked paths, ignore commented `auth-key` lines, keep existing directory modes, and start Android helpers through `/system/bin/sh` so `noexec` shared storage can still run `sh` on the shortcut.
- **Rollback:** Stop the platform service (`systemctl`, `service mihomo-tailscale stop`, or Android `control.sh stop`) and delete the installed client directory if needed.

