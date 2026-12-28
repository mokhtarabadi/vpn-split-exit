# Decisions — mihomo slice

## ADR-001 (2026-12-11): Phase A hybrid — Mihomo decides, kernel tunnels carry

> Note: superseded by ADR-005 (full Mihomo switch).

**Status:** Accepted (Manager-approved plan, hybrid first).

**Context:** AI/Spotify services sit behind Cloudflare/CDN anycast ranges.
Routing whole CDN ranges via Proton would pull most of the internet into
the Proton tunnel. Kernel routing is IP-only and cannot match domains.

**Decision:** Mihomo TUN mode performs domain matching (fake-ip DNS +
TLS/QUIC SNI sniffing). Outbounds are `type: direct` bound with
`interface-name:` to the existing kernel interfaces (`proton`, `tun0`,
`ens3`, `tailscale0`). No WireGuard private keys in Mihomo config.

**Alternatives rejected for now:**
- Full Mihomo userspace WireGuard outbounds for both tunnels (Proton from
  `proton.conf`, WARP via wgcf profile): the same Proton key cannot run in
  kernel wg-quick and Mihomo at once (peer-identity flapping), and it would
  retire usque MASQUE hooks before Mihomo is proven. Revisit as Phase B
  after soak, with kernel-script cleanup then.
- Kernel-only domain pinning (resolve + pin IPs in hooks): CDN IPs are
  shared/rotating; pinning drags unrelated sites along. Rejected.

**Consequences:** Rollback is stopping one unit; kernel split underneath
keeps protecting non-captured traffic (e.g. Docker) during transition.

## ADR-002 (2026-12-11): IPv6 flag set is mandatory on this host

> Note: `dns.fake-ip-range6` retired by ADR-011 (`redir-host` mode); `ipv6: true`, `tun.inet6-address`, `dns.ipv6: true`, and `SKIP_SYSTEM_IPV6_CHECK=1` remain mandatory.

**Status:** Accepted.

**Context:** `ens3` has no global IPv6 (verified: link-local only). Mihomo
checks other system interfaces for IPv6 at startup and disables the TUN
`inet6-address` when none exists (official TUN docs).

**Decision:** Always ship the full set together: top-level `ipv6: true`,
`tun.inet6-address`, `dns.ipv6: true`, `dns.fake-ip-range6`, and systemd
`Environment=SKIP_SYSTEM_IPV6_CHECK=1` (deterministic regardless of tunnel
start order; same env var already proven on Manager client machines).

## ADR-003 (2026-12-11): Server TUN safeguards (SSH / Tailscale / Docker)

> Note: superseded by ADR-006 + ADR-008.

**Status:** Accepted.

**Context:** This host is administered over SSH, serves as a Tailscale exit
node (transit traffic must bypass TUN), and runs Docker production
containers (host→container traffic must never enter TUN).

**Decision:**
- `strict-route: false` always (official warning: strict routing prevents
  access from other hosts on Linux).
- `exclude-interface: [tailscale0]`; `*.ts.net` + `100.64.0.0/10` routed via
  `tailscale0` outbound; MagicDNS resolver (`100.100.100.100`) kept via
  `nameserver-policy` + fake-ip filter.
- `route-exclude-address` includes the physical subnet and auto-detected
  Docker bridge networks (render script).
- `SRC-PORT,22,via-physical` rule plus unchanged kernel reply-path marks
  (`usque/ssh-link.sh`, `ts-relay/ts-relay-net.sh`) for transit replies.

## ADR-004 (2026-12-11): SRC-PORT 443 ordering plus STAGING_UID

**Status:** Accepted.

**Decision:** `SRC-PORT,443,via-physical` sits after `IP-CIDR,100.64.0.0/10,via-tailscale`
so relay replies to Tailscale peers exit `tailscale0` while public-internet
443 replies exit `ens3`. `STAGING_UID` empty (default) emits no `include-uid`
(full capture); non-empty emits `tun.include-uid` for soak scoping.

**Consequences:** Default render unchanged except the added 443 rule.

## ADR-005 (2026-12-12): Full Mihomo switch now

> Note: partially superseded by ADR-007, ADR-008, and ADR-009 (WARP rides MASQUE via local SOCKS5 adapter instead of wgcf WireGuard).

**Status:** Accepted (Manager-approved revision).

**Decision:** Replace kernel tunnels with Mihomo userspace WireGuard
outbounds (`via-proton` translated from `proton.conf`, `via-warp` from a
wgcf profile with derived Reserved bytes). Secret assignment: Manager-run
render under sudo reads both secret files into root-owned
`/etc/mihomo/config.yaml`; Hands never reads keys and dry-runs mask them.
The same Proton key never runs in kernel wg-quick and Mihomo at once:
switchover stops kernel units first (Manager-run), and the Mihomo unit no
longer Wants them, so stopped units stay stopped. Kernel scripts retire
only at the proof gate after soak.

**Consequences:** `mihomo0` is the only tunnel layer; rollback before
retirements is stop Mihomo + restart kernel units + probe-split must pass.

## ADR-006 (2026-12-12): Transit capture, bridge exclusion, endpoint binding

> Note: superseded by ADR-008.

**Status:** Accepted (raw-base refinement of ADR-005).

**Context:** After the raw pre-step the kernel default route is `ens3`
direct. If Tailscale transit bypassed TUN it would exit raw (FR direct IP),
defeating the exit node. Docker published-port replies ingress bridges;
capturing/terminating them in userspace would break conntrack DNAT
expectations. WireGuard endpoint dials from inside the TUN host must not
loop into table 2022.

**Decision:**
- `tailscale0` is NOT in `tun.exclude-interface`: exit-node transit enters
  TUN and exits via the WireGuard outbounds by rule (SNI/IP). Tailscaled's
  own sockets are local traffic: control/DERP match `MATCH` (WARP);
  peer destinations `100.64.0.0/10` use `via-tailscale`.
- Docker bridges (`docker0`, `br-*`, auto-detected at render) ARE in
  `exclude-interface`: published-port replies stay kernel-routed;
  container-initiated egress uses main-direct for now (documented
  tradeoff, revisitable with dedicated study).
- Both WireGuard outbounds carry `interface-name: ens3` (deterministic
  endpoint bypass; auto-detect would bind implicitly).
- Inbound host services: delivery is local (unaffected); replies are
  captured and pinned by `SRC-PORT` rules (22, 443 today). Any future
  public host port needs its own `SRC-PORT,<port>,via-physical` rule.

**Consequences:** One Mihomo process owns all host + exit-node routing;
Docker publishing remains kernel-native; S4 must verify peer transit and
container publishing explicitly.

## ADR-007 (2026-12-12): WARP rides MASQUE via a local SOCKS5 adapter

**Status:** Accepted (empirical).

**Context:** Cloudflare's WARP WireGuard endpoint is unreachable from this
host: a kernel `wireguard` test interface with the same wgcf credentials
produced `handshake_epoch 0` and 100% packet loss to 1.1.1.1, and Mihomo's
`type: wireguard` outbound timed out identically. Proton's WireGuard works,
so this is WARP-specific, not UDP in general.

**Decision:** WARP egress is provided by `usque` (MASQUE over 443/QUIC),
exposed as a loopback-only SOCKS5 proxy (`127.0.0.1:40000`) and consumed by
Mihomo as `via-warp: {type: socks5}`. Mihomo remains the single routing
decision maker (rules, TUN, DNS, replies); the adapter only carries WARP.

- Adapter unit `usque-warp-socks.service` runs as the unprivileged system
  user `usque` (uid from `id -u usque`) with `-l --system-dns`; it keeps
  `/etc/usque/config.json` (WARP account data) at `640 root:usque` and
  `/etc/usque` at `750 root:usque`.
- The TUN excludes that UID (`tun.exclude-uid: [<usque uid>]`), otherwise
  the adapter's own MASQUE dial would be captured and loop back into the
  default outbound.
- `mihomo.service` is ordered `After=`/`Wants=` the adapter.

**Consequences:** Two runtime processes (mihomo + usque adapter) instead of
one; this is forced by the host's network, not a design choice. If a future
host can reach 162.159.192.0/24 UDP 2408, `via-warp` can revert to a native
WireGuard outbound and the adapter unit retired.

## ADR-008 (2026-12-12): Container transit captured; cloudflared UID excluded; stack stays mips

**Status:** Accepted (empirical supersession of the ADR-006 bridge exclusion).

**Context:** With bridges excluded, Docker container egress left via `ens3`
direct (the unclear VPS IP the Manager wanted gone). Sing-tun auto-route
only matches locally generated traffic (`iif lo`); forwarded packets hit a
terminal `nop` rule and die as unreachable. Three candidate mechanisms were
tested live on this host:

- All four TUN stacks (`mips`, `gvisor`, `mixed`, `system`) fail container
  egress identically when bridges are merely un-excluded, so the stack is
  not the cause. `system`/`mixed` are additionally unusable with a firewall
  on, and `gvisor` shows heavy UDP loss in community benchmarks. **Stack
  stays `mips`** (official default/recommendation).
- `auto-redirect` (nft REDIRECT of transit TCP into the tun listener) drops
  forwarded flows silently on every stack (no journal line, SYN retransmits).
- `strict-route` does not change the Linux rule set at all.

**Decision:**
- `tun.include-interface: [lo, <docker bridges...>]` with
  `auto-redirect: false`: forwarded packets are *routed* into `mihomo0`
  (rules `from all iif <bridge> lookup 2022`) and handled as transit flows.
  Verified: container egress trace `warp=on loc=FR`; host capture intact;
  loopback-bound published ports unaffected (all host-published ports here
  bind `127.0.0.1`); full probe green. No custom ip/iptables rules — the
  mechanism is pure Mihomo configuration.
- `cloudflared` runs as dedicated system user `cloudflared` (uid in
  `tun.exclude-uid` next to `usque`): its QUIC dials to the edge are
  captured-and-dropped via the SOCKS5 adapter and its documented
  `TUNNEL_PROTOCOL=http2` env is not honoured by the token tunnel, while
  direct QUIC registers 4 connections. Verified `readyConnections=4` with
  the TUN up.
- WARP WireGuard remains unreachable from this host on every tested
  endpoint (`162.159.192.1:2408`, `162.159.193.5:2408`,
  `162.159.192.1:500`, kernel and userspace, with/without `reserved`), so
  ADR-007's MASQUE adapter is retained and `provision-warp.sh`/wgcf
  artifacts were deleted as leftovers.

**Consequences:** Container traffic follows the same domain rules as host
traffic (default → WARP; AI/Google/Spotify → Proton by SNI/IP).
`route-exclude-address` still bypasses container-subnet *destinations*
(host→container traffic stays direct).

## ADR-009 (2026-12-12): WARP adapter built from pinned usque PR #107 (UDP ASSOCIATE fix)

**Status:** Accepted (empirical, upstream issue Diniboy1123/usque#105).

**Context:** Released usque builds reject standard SOCKS5 UDP ASSOCIATE
clients (Mihomo and curl alike): the association is keyed by full ip:port,
while RFC 1928 clients use an ephemeral UDP socket. Verified locally with a
handwritten ASSOCIATE client: release binary times out with an ephemeral
port and answers with a same-port bind; the PR #107 build
(`fix/udpassociatebind`) answers in both modes. The host `curl` has no
HTTP/3 support at all, which invalidated earlier QUIC probes — the Python
ASSOCIATE client is the reliable test. Native WARP WireGuard inside Mihomo
remains unreachable from this host on every tested endpoint/port
(162.159.192.1:2408, 162.159.193.5:2408, 162.159.192.1:500, with reserved
bytes; 162.159.193.5:4500 untested after credential cleanup), so the
MASQUE adapter from ADR-007 stays.

**Decision:** `install-service.sh` builds the adapter from pinned commit
`79e3848a0060a054abbdccf24ea12f18524bb616` with a sha256-pinned Go 1.27.5
toolchain and stamps the built commit to skip rebuilds. Any build failure
falls back to the pinned release binary (TCP fully working, UDP ASSOCIATE
limitation documented). Mihomo-side fallback (`NETWORK,udp → via-proton`)
was considered and rejected while the adapter fix works: it would move all
default-path UDP to the US exit.

**Consequences:** UDP/QUIC through WARP works again (verified end-to-end:
Python ASSOCIATE client via the production adapter, plus Mihomo path).
Supply chain now includes an unmerged upstream PR — revisit when usque
ships a release containing the fix, then pin that release instead.

## ADR-010 (2026-12-12): Native Mihomo type: masque replaces usque SOCKS5 adapter

> Note: supersedes ADR-007 and ADR-009 (retires `usque-warp-socks.service` and PR #107 Go build).

**Status:** Accepted (empirical Phase 1 Branch A).

**Context:** Live host audit showed `usque-warp-socks.service` logging repeated `udp address 127.0.0.1:PORT is not associated with tcp` warnings and occasional `write: broken pipe` errors, while requiring an out-of-tree Go build from PR #107. Phase 1 empirical testing on installed `mihomo v1.19.34` (`adapter/outbound/masque.go`) proved Mihomo natively supports `type: masque` outbounds (ECDSA base64 DER `private-key` and `public-key`, `ip`, `ipv6`, `mtu: 1280`, `udp: true`, `ip-version: dual`, `interface-name: ens3`). Isolated `/tmp` testing passed IPv4 (`warp=on`), IPv6 (`2a09:bac1:...`), and UDP DNS (`1.1.1.1:53`).

**Decision:**
- `mihomo/render-mihomo-config.sh` parses `/etc/usque/config.json` (stripping PEM headers from `endpoint_pub_key` and `private_key`) and emits `via-warp` as `type: masque` directly inside Mihomo.
- `mihomo/install-service.sh` and `mihomo/mihomo.service` drop the `usque-warp-socks` dependency and Go PR #107 build chain, retiring `usque-warp-socks.service` and `/usr/local/bin/usque` after `mihomo -t` passes.
- `tun.exclude-uid` retains `cloudflared` only; `via-warp` binds `interface-name: ens3` for endpoint loop avoidance.

**Consequences:** Single-process Mihomo owns both Proton WireGuard and Cloudflare WARP MASQUE with zero SOCKS5 UDP ASSOCIATE warnings and no external Go build supply-chain dependency. Rollback is reverting to the prior commit and re-running `install-service.sh`.

## ADR-011 (2026-12-12): Switch server DNS from fake-ip to redir-host over Cloudflare DoH

**Status:** Accepted (Variant A).

**Context:** In `fake-ip` mode, Mihomo's DNS hijack returned `198.18.0.0/16` and `fdfe:dcba:9876::/64` ULA addresses to host processes and host-networked Docker containers (`blowsh-singleton`). `blowsh` validates resolved IPs before connecting and rejected `fdfe:dcba:9876::f` with `SSRF guard: resolves to private address`.

**Decision:**
- Switch `dns.enhanced-mode` from `fake-ip` to `redir-host` with `cache-algorithm: arc`, `default-nameserver: [1.1.1.1, 1.0.0.1]`, `nameserver: [https://1.1.1.1/dns-query, https://1.0.0.1/dns-query]`, `direct-nameserver: [1.1.1.1, 1.0.0.1]`, `proxy-server-nameserver: [1.1.1.1, 1.0.0.1]`, and `nameserver-policy: {'+.ts.net': '100.100.100.100'}` (Variant A: direct Cloudflare DoH rather than `#via-warp` to avoid extra tunnel hop and `respect-rules` coupling).
- Remove `profile.store-fake-ip` and all `fake-ip-*` keys; keep `tun.inet6-address`, `dns.ipv6: true`, `SKIP_SYSTEM_IPV6_CHECK=1`, and `sniffer` (`force-dns-mapping: true` + `override-destination: true`) so domain routing on shared CDN IPs remains intact.
- Add real-IP DNS assertions (`ipleak.net` public IPv4 + global IPv6) to `mihomo/probe-mihomo.sh`.

**Consequences:** Host tools and `blowsh` receive real public DNS answers (`0.025–0.070s` DoH) without triggering SSRF guards, while domain/SNI routing continues via `sniffer` + `force-dns-mapping`. Rollback: revert `mihomo/render-mihomo-config.sh` and re-run `sudo bash mihomo/install-service.sh`.

## ADR-012 (2026-12-12): Optional free-US provider exit for porn category and BitTorrent signals

**Status:** Accepted (Manager-approved plan).

**Context:** The Manager requested a third exit fed by a public free-VPN subscription (`Au1rxx/free-vpn-subscriptions`, `clash-US.yaml`): the file serves a top-level `proxies:` list mixing VLESS/Reality, Shadowsocks, VMess and Hysteria2 nodes (duplicates present; some Hysteria2 nodes carry `skip-cert-verify: true`, which would expose routed traffic to MITM by that operator). Mihomo has no BitTorrent DPI: peer traffic uses encrypted uTP on randomized ports, so only tracker/announce domains and the classic 6881-6889 listen range are rule-matchable signals. Upstream guidance (Mihomo issue #1298) notes a url-test group fed by `use:` sticks to the first node unless the provider health-check is enabled.

**Decision:**
- `render-mihomo-config.sh` emits a `free-us` proxy-provider (`type: http`, fetched via `DIRECT` like the existing rule-providers, interval 86400, cache `./providers/free-us.yaml`) with provider health-check enabled (`generate_204`, interval 300, timeout 5000, lazy true).
- A `via-free-us` proxy-group (`type: url-test`, `use: [free-us]`, interval 300, tolerance 50, lazy true) fronts it using all nodes from `free-us` without `filter` or `exclude-filter` (Manager O2 decision, superseding the earlier name-filter approach), relying on `override.skip-cert-verify: false` and provider `health-check` (`generate_204`, interval 300, timeout 5000, lazy true) to enforce TLS certificate verification and prune dead or bad-cert nodes automatically.
- A `category-porn` rule-provider (`.mrs`, domain behavior, MetaCubeX/meta-rules-dat — same source/format as `openai`/`anthropic`/`google`/`spotify`) plus `RULE-SET,category-porn,via-free-us`, `DOMAIN-KEYWORD,torrent,via-free-us` and `DST-PORT,6881-6889,via-free-us` sit before `MATCH,via-warp`.
- `FREE_US_ENABLED` (default `1`) and `FREE_US_URL` env gates in the renderer; `config.example.yaml` mirrors the enabled shape; `probe-mihomo.sh` asserts a `category-porn` domain chains via `via-free-us`.

## ADR-013 (2026-12-19): Explicit porn-domain overrides + ECH/DoH sniffing limits

**Status:** Accepted.

**Context:** The `category-porn` rule set does not cover every porn site (confirmed misses: `onlyfans.com`, `fansly.com`, `fux.com`), which fell through to `MATCH,via-warp`. Additionally, mihomo's sniffer supports TLS/QUIC/HTTP only and cannot decrypt ECH (Encrypted Client Hello); clients using ECH expose no readable SNI, so those connections have no host and fall to `MATCH` (WARP).

**Decision:**
- Add explicit `DOMAIN-SUFFIX` rules in `render-mihomo-config.sh` for confirmed misses (`onlyfans.com`, `fansly.com`, `fux.com`) before `MATCH,via-warp`.
- Block DNS HTTPS/SVCB records (qtype 65) via `disable-qtype-65: true` in the DNS section, which strips ECH parameters from client DNS answers and forces fallback to A/AAAA + normal TLS with visible SNI. This makes ECH traffic sniffable and routeable instead of falling to `MATCH`.
- No other sniffer config change: `parse-pure-ip`, `force-dns-mapping`, and `override-destination` are already optimal. DoH alone does not break routing because SNI is still present unless ECH is also used.
- Document the ECH limitation; clients that require porn routing must disable ECH or use non-ECH paths.

**Consequences:** The three sites now route via `via-free-nl` (renamed from `via-free-us` in ADR-014). Future misses can be added as `DOMAIN-SUFFIX` lines. ECH traffic remains WARP-routed by design (unsniffable). Rollback: revert the added lines and re-render.

## ADR-014 (2026-12-21): Free exit moves from the US list to the Netherlands list

**Status:** Accepted (Manager request).

**Context:** `output/by-country/` publishes `clash-US.yaml` and has no Netherlands file. The Netherlands nodes live at `output/country/NL/clash-0001.yaml`. That clash document contains `ss`, `vless`, `vmess`, `trojan`, and `hysteria2`. The sibling sing-box and v2ray files are the same nodes in other client formats. Mihomo's HTTP proxy-provider consumes the clash document. A name filter would drop types, so the provider stays unfiltered. The US names and `/etc/mihomo/providers/free-us.yaml` are leftovers once the URL changes.

**Decision:**
- Rename the provider to `free-nl`, the group to `via-free-nl`, and the env gates to `FREE_NL_ENABLED` / `FREE_NL_URL`.
- Default URL is `https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/country/NL/clash-0001.yaml`.
- Keep `override.skip-cert-verify: false`, the health-check, and no `filter` or `exclude-filter`, so every proxy type in the file stays eligible.
- `install-service.sh` deletes `/etc/mihomo/providers/free-us.yaml` after `mihomo` restarts or starts and `systemctl is-active --quiet mihomo` succeeds, or immediately when `mihomo` is confirmed inactive.
- Setting `FREE_US_ENABLED` or `FREE_US_URL` makes the renderer exit 1. `FREE_NL_URL` must be `http://` or `https://` and must not contain whitespace, quotes, `#`, or backslashes.
- The probe rejects the retired env vars, treats only HTTP 404 as proof that `via-free-nl` is absent when disabled, and fails if `via-free-us`, the `free-us` provider, or the old cache file is still present.
- `via-proton` (`type: wireguard`) and `via-warp` (`type: masque`) are unchanged.

**Consequences:** Porn-category and torrent-signal traffic egresses through Netherlands free nodes of every type in that clash file. Proton and WARP are untouched. Rollback: set `FREE_NL_URL` back to the US clash URL and re-run install, or set `FREE_NL_ENABLED=0`.

## ADR-015 (2026-12-22): IPv6 hardening for exit-node transit

**Status:** Accepted.

**Context:** The IPv6 flag set (ADR-002/011) brought up the TUN v6 address and AAAA DNS, but three gaps remained: (1) the repo never managed `net.ipv6.conf.all.forwarding` (it is currently 1 on this host but not guaranteed across rebuilds or boots), which Tailscale's exit-node setup requires for forwarded v6 transit (host-local `curl -6` does not exercise the kernel forward path); (2) the probe asserted only the IPv4 auto-route rule (`ip rule show` is inet-only) and never checked the v6 default route in table 2022; (3) the rules had no v6 counterparts for the Tailscale ULA (`fd7a:115c:a1e0::/48`) or for loopback/link-local/ULA, so v6 peers and private destinations fell through to `MATCH,via-warp`.

**Decision:**
- Ship `mihomo/ipv6-forwarding.conf`; `install-service.sh` installs it as `/etc/sysctl.d/90-mihomo-ipv6-forwarding.conf` and applies it with `sysctl -q -p` (idempotent).
- Add `IP-CIDR6,fd7a:115c:a1e0::/48,via-tailscale,no-resolve` immediately after the `100.64.0.0/10` rule and before `SRC-PORT,443` (mirrors ADR-004 ordering); add `::1/128`, `fe80::/10`, and `fc00::/7` via `via-physical` after the Tailscale rule.
- `probe-mihomo.sh` asserts `ip -6 rule 9000`, the v6 default route in table 2022, `net.ipv6.conf.all.forwarding=1`, a US exit over IPv6 for `chatgpt.com` (via-proton), and a v6-only destination (`ipv6.icanhazip.com`) reachable through WARP.

**Consequences:** IPv6 exit-node transit works after install, and the probe fails if v6 capture or forwarding regresses. Enabling forwarding stops Router Advertisement processing on interfaces that accept RAs (tailscale/tailscale#6826); `ens3` has no global IPv6 here, so nothing is lost. Rollback: remove the sysctl drop-in and the v6 rule lines, then re-render and re-install.

## ADR-016 (2026-12-22): Prefer IPv6 on proxied outbounds

**Status:** Superseded by ADR-017.

**Context:** `ip-version: dual` does not mean "IPv6 first": in mihomo's dialer both families are started as primary racers and whichever connects first wins (the `tcp-concurrent: true` path). In practice IPv4 usually wins. This showed up as Google's IPv6 test reporting no IPv6 while BrowserLeaks' IPv6-only leak endpoint reported the WARP IPv6, and as WebRTC/STUN seeing the Proton US IPv4 instead of the US IPv6 that native Tailscale produced (Tailscale forwards the OS's IPv6 choice instead of terminating and re-dialing). Local dialer test for the same dual-stack host: `dual` opened `104.16.123.96:443`; `ipv6-prefer` opened `[2607:f2d8:4010:51::5]:443`.

**Decision:** Set `ip-version: ipv6-prefer` on every outbound that dials a hostname: the client `tailscale` outbound; the server `via-proton`, `via-warp`, `via-physical`, and `via-tailscale` outbounds; and the `free-nl` provider override. In mihomo this maps to `dialer.WithPreferIPv6()`: the IPv6 racer is primary and IPv4 is only a fallback returned after 300ms if v6 has not connected.

**Consequences:** Every dual-stack destination keeps its IPv6 path (Proton US IPv6 for Google/AI/Spotify, WARP IPv6 for general egress, tailnet IPv6 for Tailscale), so Google's IPv6 test, BrowserLeaks, and STUN all see IPv6. IPv4-only destinations still work via the fallback; a broken AAAA costs at most 300ms. `via-physical` is the one trade-off: direct Iranian domains that publish AAAA but are unreachable over IPv6 pay that 300ms before falling back. The probe asserts that plain (non `-6`) requests to `chatgpt.com` and Cloudflare report IPv6 exits. Rollback: remove the `ip-version` lines (or set them back to `dual`), re-render, and re-install.

## ADR-017 (2026-12-24): Dual-stack dial, system path decides

**Status:** Accepted. Supersedes ADR-016.

**Context:** Full IPv6 support stays required: `ipv6: true`, `dns.ipv6: true`, TUN `inet6-address`, `SKIP_SYSTEM_IPV6_CHECK=1`, and IPv6 forwarding. ADR-016 forced `ip-version: ipv6-prefer`, so IPv6 won whenever an AAAA existed. The requested behavior is the opposite preference: keep both families, and let the dial race choose.

**Decision:** Set `ip-version: dual` on the same outbounds ADR-016 covered: client `tailscale`; server `via-proton`, `via-warp`, `via-physical`, and `via-tailscale`; and the `free-nl` provider override. Built-in `DIRECT` is already dual-stack. In Mihomo, `dual` starts both families and keeps the first successful connection. UDP resolution still returns an IPv4 address when an A record exists. Server DNS sets `ipv6-timeout: 300` so the combined A/AAAA lookup waits for AAAA instead of the 100ms default.

**Consequences:** IPv6 remains usable. `curl -6` to WARP, Google, and an IPv6-only host must still succeed. A plain request may exit on IPv4 or IPv6. The probe accepts either family on plain requests and still fails if forced IPv6 egress breaks. Re-render and re-install to apply this on the host. Rollback: set those `ip-version` lines back to `ipv6-prefer`.

## ADR-018 (2026-12-25): Server-side ad blocking via MetaCubeX category-ads-all.mrs

**Status:** Accepted (Manager-approved Option O1).

**Context:** `mihomo/render-mihomo-config.sh` had no ad-blocking rule-provider or `REJECT` rule, whereas the client config (`ts-relay/clients/mihomo-tailscale.yaml`) already blocked ads via `Chocolate4U/Iran-clash-rules`. Live verification on `2026-12-25` confirmed `MetaCubeX/meta-rules-dat` (`meta` branch, commit `d03eb1d`, daily build) serves `geo/geosite/category-ads-all.mrs` (8,341 bytes, 916 upstream v2fly rules) at HTTP 200 with canonical ad coverage (`+.doubleclick.net`, `+.googlesyndication.com`, `+.googleadservices.com`, `+.adservice.google.com`) and zero false positives across core AI, Google, Spotify, Tailscale, Cloudflare, and `free-nl` domains (only three Spotify ad/event tracker subdomains overlap `spotify.com`/`scdn.co`). Official Mihomo docs confirm `REJECT` intercepts outbound traffic immediately while `REJECT-DROP` silently drops requests; rule-level `REJECT` avoids coupling `redir-host` DNS (`ADR-011`) to `rcode://` policies.

**Decision:**
- Add `ADS_BLOCK_ENABLED` (default `1`, validated `0|1`) to `mihomo/render-mihomo-config.sh` mirroring `FREE_NL_ENABLED`.
- Emit `category-ads-all` (`type: http`, `behavior: domain`, `format: mrs`, `interval: 86400`, `proxy: DIRECT`, `path: ./rules/category-ads-all.mrs`, `url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-ads-all.mrs`) matching the five existing `MetaCubeX` `.mrs` providers.
- Place `- RULE-SET,category-ads-all,REJECT` immediately after the physical, Tailscale, and private IPv4/IPv6 guards (`IP-CIDR6,fc00::/7,via-physical,no-resolve`) and before AI/Google/Spotify (`DOMAIN-SUFFIX,openai.com,via-proton`), `free-nl`, and `MATCH,via-warp` so Google and Spotify ads are rejected rather than routed to `via-proton` while infrastructure guards stay untouchable.
- Mirror the enabled shape in `mihomo/config.example.yaml` and add controller `/providers/rules` (`Domain`, `MrsRule`, `ruleCount > 0`) plus live `doubleclick.net` immediate-reject assertions (and `ADS_BLOCK_ENABLED=0` absence check) to `mihomo/probe-mihomo.sh`.

**Consequences:** Host processes, Docker containers, and Tailscale exit-node transit gain lightweight, low-false-positive ad blocking without touching `via-proton`, `via-warp`, `via-free-nl`, IPv6, or `redir-host` DNS. Live apply requires Manager-run `sudo bash mihomo/install-service.sh` and `bash mihomo/probe-mihomo.sh`. Rollback: `sudo ADS_BLOCK_ENABLED=0 bash mihomo/install-service.sh`, or revert the commit and re-run `install-service.sh`.

## ADR-019 (2026-12-25): Selectable routing presets (full, proton, warp, split) and retaining ADR-011 DNS

**Status:** Accepted (Manager-approved Option O1).

**Context:** Operators needed a way to keep the existing full split-routing setup while switching the exit node on demand into simple single-exit modes (all-Proton or all-WARP with zero split rules) or a two-exit split mode (AI/Google/Spotify via Proton, rest via WARP, without Free-NL), with immediate live deployment of all-Proton and 100% IPv6 support intact. Moving DNS into Proton (`10.2.0.1#via-proton` or `dns.enable: false`) was empirically evaluated on `2026-12-25`: direct Cloudflare DoH (`ADR-011`) measured `88 ms` median (`40–120 ms`, `<1 ms` ARC cached) versus `635 ms` median HTTPS round-trip through US `via-proton`; official Proton docs conflict on IPv6 `AAAA` support over `10.2.0.1`; and `/etc/resolv.conf` points to Tailscale MagicDNS (`100.100.100.100`, `fd7a:115c:a1e0::53`) while Linux TUN `auto-route: true` defaults `dns-mode` to `hijack`, making `dns.enable: false` unsuitable.

**Decision:**
- Add `PRESET=full|proton|warp|split` (default `full`) across `mihomo/render-mihomo-config.sh`, `mihomo/install-service.sh`, and `mihomo/probe-mihomo.sh`, failing closed on unknown values or contradictory `FREE_NL_ENABLED=1` / `FREE_NL_URL` outside `full`.
- Preserve 100% IPv6 (`ipv6: true`, `tun.inet6-address`, `SKIP_SYSTEM_IPV6_CHECK=1`, `ipv6-forwarding.conf`, `dns.ipv6: true`, `dns.ipv6-timeout: 300`, `ip-version: dual`), `ADR-011` direct Cloudflare DoH (`redir-host`), `cloudflared` UID exclusion, Docker bridge capture/exclusions, and all 11 infrastructure safety guards (SSH `:22`, Tailscale v4/v6, SNI relay `:443`, private v4/v6 CIDRs) across every preset.
- In simple presets (`proton`, `warp`), emit only the active upstream outbound, default `ADS_BLOCK_ENABLED` to `0` (opt-in `1`), omit `rule-providers:` when empty, and disable `sniffer` and `disable-qtype-65` unless `ADS_BLOCK_ENABLED=1`.
- Scope secret readability checks in `mihomo/install-service.sh` and `render-mihomo-config.sh` to the preset's required outbounds, and extend `mihomo/probe-mihomo.sh` to verify preset-specific outbounds (including HTTP 404 absence of unused outbounds), IPv4/IPv6 egress, container egress, and UDP/123.
- Keep `ts-relay/clients/mihomo-tailscale.yaml` unchanged; Tailscale clients automatically inherit the active server preset for foreign traffic.

**Consequences:** Operators can preview, deploy, and probe any of the four presets with a single `PRESET=...` env var (`sudo PRESET=proton bash mihomo/install-service.sh` and `PRESET=proton bash mihomo/probe-mihomo.sh`), keeping fast `ADR-011` DNS and proven IPv6 `AAAA` resolution everywhere. Rollback: `sudo PRESET=full bash mihomo/install-service.sh`, or revert the commit and re-run `install-service.sh`.

## ADR-020 (2026-12-25): Server DNS moves from HTTP/2 DoH to plain UDP (1.1.1.1, 1.0.0.1, 8.8.8.8)

**Status:** Accepted (Manager-approved Option O1-Speed; updates ADR-011 transport while retaining `redir-host`, `arc` cache, and full IPv6).

**Context:** Live `dig @1.1.1.1` benchmarks on the FR VPS on `2026-12-25` showed current `ADR-011` HTTP/2 DoH (`https://1.1.1.1/dns-query`, `https://1.0.0.1/dns-query`) incurring a `78 ms` cold TLS/H2 wake-up spike (`kernel.org A`), `3–14 ms` warm-connection cold lookups, and a `24 ms` reconnect outlier on `freebsd.org A` (warm ARC cache hits: `0 ms`). Meanwhile `default-nameserver`, `direct-nameserver`, and `proxy-server-nameserver` already used plaintext UDP `1.1.1.1`/`1.0.0.1`. The Manager prioritized maximum DNS speed (`Brainstorm O1`, tradeoff `T1`).

**Decision:**
- Switch server `dns.nameserver`, `default-nameserver`, `direct-nameserver`, and `proxy-server-nameserver` in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` to plain UDP `[1.1.1.1, 1.0.0.1, 8.8.8.8]` across all presets (`full`, `proton`, `warp`, `split`), providing zero TLS handshake stalls and multi-provider Cloudflare + Google failover.
- Retain `enhanced-mode: redir-host`, `cache-algorithm: arc`, `ipv6: true`, `ipv6-timeout: 300`, `nameserver-policy: {'+.ts.net': '100.100.100.100'}`, `direct-nameserver-follow-policy: false`, and preset-coupled `disable-qtype-65` unchanged so `blowsh` SSRF safety and 100% IPv6 remain intact.
- Extend `mihomo/probe-mihomo.sh` (`_dns_check`) to validate real global public IPv4/IPv6 answers and print measured `dig` query time in milliseconds (warning if `> 500 ms`).

**Consequences:** Eliminates idle TLS/H2 wake-up spikes on cold lookups while keeping `0 ms` ARC cache hits and multi-provider resilience. Trade-off: VPS-to-Cloudflare/Google DNS queries traverse the FR datacenter uplink unencrypted. Apply live with `sudo PRESET=proton bash mihomo/install-service.sh` and `sudo PRESET=proton bash mihomo/probe-mihomo.sh`. Rollback: restore `https://1.1.1.1/dns-query` and `https://1.0.0.1/dns-query` in `render-mihomo-config.sh` and re-run `install-service.sh`.

## ADR-021 (2026-12-25): Align server DNS with each preset's active exit tunnel across all presets

**Status:** Accepted (Manager-approved Option O1 / D1b; supersedes ADR-020 direct `nameserver` transport while preserving `redir-host`, `arc` cache, and full dual-stack IPv4+IPv6).

**Context:** After deploying `PRESET=proton` with `ADR-020` direct FR VPS UDP DNS (`1.1.1.1`, `1.0.0.1`, `8.8.8.8`), BrowserLeaks confirmed zero Iran or VPS IP leaks (`146.70.230.132` and `2a0d:5600:4f:22::12` both Los Angeles US) but reported `50` EU DNS servers (`46` Google Brussels from `8.8.8.8` and `4` Cloudflare Paris from `1.1.1.1`/`1.0.0.1`) because server Mihomo dialed DNS directly over `ens3` instead of through the active exit tunnel. Non-root `/usr/local/bin/mihomo -t` verified all tunnel-aligned DNS shapes (`#via-proton`, `#via-warp`, and split `rule-set:` `nameserver-policy`) in `0–2 ms` with zero warnings.

**Decision:**
- Derive `DNS_DEFAULT_TARGET="$MATCH_TARGET"` in `mihomo/render-mihomo-config.sh` and emit `nameserver: [1.1.1.1#$DNS_DEFAULT_TARGET, 1.0.0.1#$DNS_DEFAULT_TARGET]` (`#via-proton` for `proton`, `#via-warp` for `full`/`split`/`warp`), eliminating the EU/US geo-mismatch while preserving 100% proven `A` + `AAAA` dual-stack IPv6 resolution.
- In `full` and `split` presets (`USE_SPLIT_RULES=1`), route Proton-bound AI, Google, and Spotify `rule-set:` and inline `+.domain` keys in `nameserver-policy` through `[1.1.1.1#via-proton, 1.0.0.1#via-proton]` so split domains resolve in Los Angeles US alongside their Proton exit; keep `category-porn` on `#via-warp` so untrusted free-NL nodes never see DNS queries.
- Remove `8.8.8.8` everywhere on the server (eliminating all Google Belgium servers) and keep direct `[1.1.1.1, 1.0.0.1]` for `default-nameserver`, `direct-nameserver`, and `proxy-server-nameserver` so tunnel startup and `DIRECT` provider downloads never deadlock.
- Mirror `PRESET=full` in `mihomo/config.example.yaml` and add `_dns_tunnel_check` to `mihomo/probe-mihomo.sh` verifying live `/etc/mihomo/config.yaml` alignment alongside real public IPv4/IPv6 `_dns_check`. Leave `ts-relay/` untouched (no phone YAML reload required).

**Consequences:** BrowserLeaks DNS region matches the active exit on every preset (Cloudflare Los Angeles US on `proton`, Cloudflare FR on `warp`, per-exit aligned on `full`/`split`), ARC warm hits stay `0 ms`, and US CDN edges align with Proton LA egress. Trade-off: cold lookups in `PRESET=proton` add one FR-to-US WireGuard RTT (`~130–160 ms`). Apply live with `sudo PRESET=proton bash mihomo/install-service.sh` and `sudo PRESET=proton bash mihomo/probe-mihomo.sh`. Rollback: revert commit and re-run `install-service.sh`.

## ADR-022 (2026-12-25): Route VPS tailscaled exit-node DNS through Mihomo local listener 198.19.0.1:53

**Status:** Accepted (Manager-approved Option O1; complements ADR-021 across all four presets).

**Context:** Even after deploying `PRESET=proton` with `ADR-021` tunnel-aligned DNS, BrowserLeaks continued showing Google Brussels (`2a00:1450:400c:c28::123`) and Cloudflare Paris (`2400:cb00:987:1024::ac40:b33e` / `::ac40:b30c`) alongside the FR VPS IP (`194.76.154.148` / `194.76.154.122`). Root-cause verification proved:
- Mihomo's own DNS (`@1.1.1.1` / `/dns/query`) resolved cleanly via Proton US (`146.70.230.181`, `2400:cb00:1407:1024::6816:c2be`).
- Both official Tailscale app clients and Mihomo `type: tailscale` clients (`adapter/outbound/tailscale.go` `DialContext` / `ResolveUDP` -> `lc.QueryDNS`) send exit-node DNS queries to VPS `tailscaled` (`100.100.100.100`).
- VPS `tailscaled` read `/etc/resolv.pre-tailscale-backup.conf` (`1.1.1.1`, `8.8.8.8`), upgraded both to DoH TCP/443 (`net/dns/publicdns/publicdns.go`), and dialed them with `fwmark 0x80000/0xff0000` (matching `ip rule 5210: lookup main`), bypassing `mihomo0` and leaking directly out `ens3` (`194.76.154.73:34410 -> 8.8.8.8:443`, `194.76.154.73:54328 -> 1.1.1.1:443`).

**Decision (Option O1):**
- Bind Mihomo's local DNS listener to `listen: 198.19.0.1:53` on `lo` across all four presets and `mihomo/config.example.yaml`. `198.19.0.1` is non-loopback, absent from `publicdns.go`, routed via kernel table `local` (priority `0`, ahead of Tailscale rule `5210`), and never exposed on public `ens3`.
- Add direct control-plane policies `'+.tailscale.com': [1.1.1.1, 1.0.0.1]` and `'+.tailscale.io': [1.1.1.1, 1.0.0.1]` so Tailscale control-plane bootstrap cannot deadlock if an upstream tunnel drops.
- Ship `mihomo/tailscale-dns-hook.sh` (installed to `/usr/local/libexec/mihomo-tailscale-dns.sh` by `mihomo/install-service.sh`) and wire `After=network-online.target tailscaled.service` plus `ExecStartPre=+`/`ExecStartPost=+`/`ExecStopPost=+` (`prepare`/`enable`/`disable`) in `mihomo/mihomo.service`. The hook adds `198.19.0.1/32` to `lo`, saves `/etc/resolv.pre-tailscale-backup.conf` once to `/etc/mihomo/resolv.pre-tailscale.orig`, points `/etc/resolv.pre-tailscale-backup.conf` exclusively to `198.19.0.1`, bounces `tailscale set --accept-dns=false/true` without restarting `tailscaled` or dropping WireGuard sessions, and restores the original resolver on stop.
- Extend `mihomo/probe-mihomo.sh` to enforce `listen: 198.19.0.1:53` and direct `+.tailscale.com`/`.io` in `_dns_tunnel_check`, reject wildcard `:53` listeners, verify `@198.19.0.1` and `@100.100.100.100` dual-stack `A`/`AAAA` answers, and reject physical VPS `/24` subnet or Google Brussels leaks in `_tailscale_dns_leak_check`.
- Leave `ts-relay/` untouched (fixes both official Tailscale clients and Mihomo `tsnet` clients with zero phone reload).

**Consequences:** Every exit-node DNS query from both official Tailscale clients and Mihomo `type: tailscale` clients now transits Mihomo's active preset tunnel with zero `194.76.154.0/24` or Google Brussels leak. Rollback: `sudo systemctl stop mihomo` automatically restores `/etc/mihomo/resolv.pre-tailscale.orig` and removes `198.19.0.1/32` from `lo`; reverting the commit and running `sudo PRESET=proton bash mihomo/install-service.sh` rolls back completely.

## ADR-023 (2026-12-26): Route Grok and xAI via Proton in full and split presets

**Status:** Accepted (Manager-approved Grok/xAI-only scope; complements ADR-019 preset gates and ADR-021 tunnel-aligned DNS).

**Context:** Live `full`/`split` routing already sent OpenAI, Anthropic, Google, and Spotify to `via-proton`, while Grok and xAI fell through `MATCH` to `via-warp`. MetaCubeX `meta-rules-dat` publishes `geosite/xai.mrs` and `geosite/xai.list`. The verified list is `+.grok.com`, `+.x.ai`, `+.grok.x.com`, `+.grokbot.com`, and `+.grokipedia.com`. There is no `grok.mrs`. `+.x.ai` covers `api.x.ai` and `docs.x.ai`. `grok.x.com` is not covered by `grok.com`, and routing all of `x.com` or `twitter.com` would pull unrelated X traffic onto Proton.

**Decision:**
- Keep Grok/xAI split rules inside `USE_SPLIT_RULES=1` only, so `PRESET=full` and `PRESET=split` emit them and `PRESET=proton`/`PRESET=warp` omit them.
- Add belt-and-braces inline `DOMAIN-SUFFIX` rules for `grok.com`, `x.ai`, `grok.x.com`, `grokbot.com`, and `grokipedia.com`, plus MetaCubeX provider `xai` at `https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/xai.mrs` and `RULE-SET,xai,via-proton`, in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml`.
- Mirror ADR-021 by resolving those five suffixes and `rule-set:xai` through `[1.1.1.1#via-proton, 1.0.0.1#via-proton]`.
- Explicitly exclude `x.com` and `twitter.com` from Proton DNS policy and Proton rules so the rest of X stays on the default WARP exit.
- Extend `mihomo/probe-mihomo.sh` with fail-closed `_dns_tunnel_check` coverage for the new policy, `chain_assert` proofs for `docs.x.ai` and `grok.com` under `full`/`split`, and `_xai_provider_check` against `/providers/rules`.
- Leave `ts-relay/` untouched. Tailscale peers inherit the server split, and the phone client YAML has no per-service AI rules.

**Consequences:** Grok and xAI DNS and traffic exit Proton US in `full` and `split`, matching the existing AI split, without moving `x.com` or `twitter.com`. Ads `REJECT` stays ahead of the new Proton rules. Rollback: revert the renderer, example YAML, probe, and docs, then the Manager re-runs the current live preset install. No secret files are edited in place.

## ADR-024 (2026-12-28): Selectable MetaCubeX categories (Task 18)

**Status:** Accepted (research + implementation in progress).

**Context:** The renderer hard-coded `category-ads-all` for ads and `category-porn` for the free-NL exit. Operators wanted a lighter ads set and more free-NL categories, but without losing validation or rollback.

**Decision:** Add two env-gated knobs:
- `ADS_CATEGORY` (default `category-ads-all`; allow-list `category-ads`, `category-ads-all`, `category-ads-and-telemetry`, `category-ads-ir`) selects the ads rule-provider name and REJECT rule.
- `FREE_NL_CATEGORIES` (comma list, default `category-porn`; allow-list `category-porn`, `category-pt`, `category-public-tracker`, `category-proxy-tunnels`, `category-vpnservices`, `category-cryptocurrency`, `category-betting-ru`) emits one provider block and one `RULE-SET,...,via-free-nl` per entry; empty disables category rules but keeps torrent signals and overrides.
Both validate strictly (no whitespace/quotes/backslashes, allow-list) and fail closed. Preset scoping unchanged: free-NL only in `full`.

**Consequences:** Backward compatible (defaults reproduce prior output). Probe and docs become data-driven. Opt-in categories stay off by default to avoid misrouting.

