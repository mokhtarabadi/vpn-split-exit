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
