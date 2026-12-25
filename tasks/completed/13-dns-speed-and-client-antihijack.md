# Task 13: Maximize server DNS speed and harden client against DNS hijacking

**File:** `tasks/qa/13-dns-speed-and-client-antihijack.md`
**Source:** manager
**Type:** improvement
**Status:** in-progress
**Submitted:** 2026-12-25T14:16:51Z
**Started:** 2026-12-25T14:14:18Z

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh` (lines 388-408)
- `mihomo/config.example.yaml`
- `mihomo/probe-mihomo.sh`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `ts-relay/clients/mihomo-tailscale.yaml` (lines 47-197)
- `ts-relay/README.md`
- `ts-relay/SETUP.md`
- `ts-relay/DECISIONS.md`
- `CHANGELOG.md`

## Goal

Optimize server Mihomo DNS for lowest cold and warm lookup latency by switching from HTTP/2 DoH to plain UDP Cloudflare + Google (`1.1.1.1`, `1.0.0.1`, `8.8.8.8`) while preserving `redir-host`, `arc` cache, and 100% IPv6, add live query-time reporting to `mihomo/probe-mihomo.sh`, and harden `ts-relay/clients/mihomo-tailscale.yaml` against Iranian ISP DNS hijacking while removing dead Electro DNS bypass entries.

## Manager's Notes

- Manager explicitly chose maximum raw DNS speed for the server (`O1-Speed`) and zero DNS hijacking for the client.
- Keep `enhanced-mode: redir-host`, `cache-algorithm: arc`, `ipv6: true`, `ipv6-timeout: 300`, `'+.ts.net': '100.100.100.100'`, and preset-coupled `disable-qtype-65` intact on the server.
- Keep `tun.dns-hijack: [any:53, tcp://any:53]` enabled on the client (local anti-leak trap blocking plaintext port-53 leaks to Iranian ISPs) and keep `prefer-h3: false` per official Mihomo `respect-rules: true` guidance.
- Use verified live RFC 8484 encrypted DoH `https://free.shecan.ir/dns-query#direct` (`ssl_verify=0`, HTTP/2 200, exact Cloudflare-matching answers on `digikala.com`, `shaparak.ir`, and `raw.githubusercontent.com`) for client `direct-nameserver`, `proxy-server-nameserver`, `rule-set:ir`, and `+.tailscale.com`, keeping IP-only `default-nameserver: [178.22.122.100, 185.51.200.2]` protected by TLS certificate verification.
- Remove the four retired Electro DNS lines (`78.157.42.100/32`, `78.157.42.101/32` at lines 68-69 and 189-190).
- Post-closure live apply (`sudo PRESET=proton bash mihomo/install-service.sh` + `sudo PRESET=proton bash mihomo/probe-mihomo.sh`) and phone YAML reload remain Manager steps.

## Brainstorming Session (Selection Reference)

- **summary:** Server DNS can cut cold lookup latency from `25-70 ms` (observed `78 ms` idle H2 wake-up) to `1-5 ms` via plain UDP `1.1.1.1`/`1.0.0.1`/`8.8.8.8` while keeping `redir-host` and `arc` cache. Client foreign DNS is already hijack-proof via `#tailscale` DoH and `tun.dns-hijack`, while plaintext UDP/53 Shecan resolvers, `raw.githubusercontent.com` direct updates, and dead Electro bypass IPs remained hijack-exposed. Selected path: **O1 (O1-Speed)** after closing Task 12.
- **persona_responses:** Software Architect (benchmark UDP vs H3/DoQ, preserve `redir-host`/`arc`/`ipv6`/`+.ts.net`, keep client `tun.dns-hijack`, avoid foreign `#tailscale` for `.ir` banks); UI/UX Designer (skipped, no UI surface); Senior Programmer (guard DoH bootstrap via IP `default-nameserver` + `#direct`, protect `rule-providers`, delete dead Electro lines, avoid flag sprawl); Project Planner (close Task 12 first, sync `ADR-020` and `ADR-007` plus phone reload notice); Sprint Strategist (MoSCoW caps Task 13 at server speed + client anti-hijack + dead-IP cleanup, WIP=1); QA Engineer (block Iran `10.10.34.x` hijack, prove `A`/`AAAA` and `blowsh` SSRF safety, guard cold-boot `rule-providers`, add falsifiable DNS ms reporting to probe); Code Reviewer (document UDP-vs-DoH trade-off in `ADR-020`, remove unused Electro bypasses, verify via non-root `mihomo -t`).
- **tradeoffs:** T1 (Server plain UDP `1-5 ms` vs encrypted H3/DoQ `5-20 ms`); T2 (Client encrypted Iranian DoH for `rule-set:ir` vs `#tailscale` DoH risking IR bank/CDN geo-blocks); T3 (Client `rule-providers` `proxy: direct` over encrypted `direct-nameserver` vs `proxy: tailscale` cold-boot risk); T4 (Keep `tun.dns-hijack` anti-leak trap vs removing it and exposing port 53 to ISP hijacking).
- **conflict_resolution:** Server UDP vs encrypted resolved by live discovery + Manager raw-speed selection (T1); client `.ir` resolver resolved to verified encrypted `https://free.shecan.ir/dns-query#direct` (T2); timing resolved by closing Task 12 before starting Task 13.
- **options_ranked:** O1 (Rank 1, Selected: server UDP + client encrypted IR/direct DoH + keep `tun.dns-hijack` + drop dead Electro IPs); O2 (Rank 2, Lost: server H3/DoQ + 100% `#tailscale` DNS loses on T1 and T2); O3 (Rank 3, Lost: dead-IP cleanup only loses on T1, T2, and T3).
- **final_recommendation:** Option `O1` (`O1-Speed`) governed by `T1`, `T2`, `T3`, and `T4`.
- **selected_path:** Close Task 12 -> run live DNS discovery -> implement `O1-Speed` across `mihomo/` and `ts-relay/` after Manager approval.

## Local TODOs

- [x] Update server DNS lists to plain UDP `[1.1.1.1, 1.0.0.1, 8.8.8.8]` in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml`
- [x] Add `_dns_check` public IPv4/IPv6 validator + `dig` query-time ms reporting to `mihomo/probe-mihomo.sh`
- [x] Harden `ts-relay/clients/mihomo-tailscale.yaml` with `https://free.shecan.ir/dns-query#direct`, anti-leak `tun.dns-hijack` comment, and removal of dead Electro IPs (`78.157.42.100/101`)
- [x] Sync `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-020`), `ts-relay/README.md`, `ts-relay/SETUP.md`, `ts-relay/DECISIONS.md` (`ADR-007`), and `CHANGELOG.md`
- [x] Run full non-root verification suite (4 server presets + example + client YAML through `mihomo -t`, client anti-hijack assertions, 11 `_dns_check` unit tests)

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` emit plain UDP `1.1.1.1`, `1.0.0.1`, `8.8.8.8` in `nameserver`, `default-nameserver`, `direct-nameserver`, and `proxy-server-nameserver` across all presets while preserving `redir-host`, `arc`, `ipv6: true`, `ipv6-timeout: 300`, `'+.ts.net': '100.100.100.100'`, and coupled `disable-qtype-65`
- [x] `mihomo/probe-mihomo.sh` validates real public IPv4 and global IPv6 DNS answers (rejecting fake-ip `198.18.0.0/15`, CGNAT `100.64.0.0/10`, private, loopback, link-local, ULA, and empty answers) and prints measured query time in ms (warning only if `> 500ms`)
- [x] `ts-relay/clients/mihomo-tailscale.yaml` keeps `tun.dns-hijack: [any:53, tcp://any:53]`, keeps `prefer-h3: false`, keeps foreign `#tailscale` Cloudflare DoH, uses `https://free.shecan.ir/dns-query#direct` exclusively for `proxy-server-nameserver`, `direct-nameserver`, `rule-set:ir`, and `+.tailscale.com`, keeps IP-only `default-nameserver`, and removes all four `78.157.42.100/101` Electro lines
- [x] All 4 server presets (`full`, `proton`, `warp`, `split`), `mihomo/config.example.yaml`, and `ts-relay/clients/mihomo-tailscale.yaml` pass non-root `/usr/local/bin/mihomo -t`
- [x] All 11 `_dns_check` unit tests and all client anti-hijack assertions pass with exit code 0
- [x] Living folder docs (`mihomo/README.md`, `mihomo/DECISIONS.md` `ADR-020`, `ts-relay/README.md`, `ts-relay/SETUP.md`, `ts-relay/DECISIONS.md` `ADR-007`) and `CHANGELOG.md` are synchronized
- [x] Live server apply and phone YAML reload remain Manager steps with zero `sudo -S` password piping and zero secrets exposed

## Verification Evidence

- **Test command:** `rtk test bash -s <<'EOF' ... EOF` (full non-root suite: `bash -n`, DSP header checks, 4 preset renders + structural assertions, `config.example.yaml` assertions, client anti-hijack assertions, `/usr/local/bin/mihomo -t` on 4 presets + example + client YAML, 11 `_dns_check` unit tests, `CHANGELOG.md` header hygiene)
- **Expected result:** `SERVER_AND_CLIENT_DNS_ASSERTIONS_OK`, 6/6 `mihomo -t` `test is successful`, `DNS_CHECK_UNIT_TESTS_OK`, `TASK13_SUITE_OK`, exit code 0.
- **Actual result:** `rtk test bash -s` exited 0 (output collapsed by RTK). Raw verification rerun printed `SERVER_AND_CLIENT_DNS_ASSERTIONS_OK`, all 6 `mihomo -t` checks `test is successful` (`t-full.yaml` 4478ms incl. MMDB download, `t-split.yaml` 0ms, `t-proton.yaml` 1ms, `t-warp.yaml` 3ms, `t-example.yaml` 4ms, `ts-relay/clients/mihomo-tailscale.yaml` 70ms), `DNS_CHECK_UNIT_TESTS_OK` (11/11 cases), and `TASK13_SUITE_OK`.
- **Exit code:** 0
- **Stack-skill skip record:** root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, ts-relay/clients/*.yaml, ts-relay/*.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t used`.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** If `free.shecan.ir` HTTPS has an outage on the client, Iranian direct/IR queries fail closed rather than falling back to plaintext ISP DNS. On the server, plain UDP DNS between the FR VPS and Cloudflare/Google is unencrypted on the datacenter uplink.
- **Rollback plan:** Revert `mihomo/render-mihomo-config.sh` (restoring DoH) and run `sudo PRESET=proton bash mihomo/install-service.sh`; revert `ts-relay/clients/mihomo-tailscale.yaml` and reload the YAML on the phone client.

---

## Execution Log & Reasoning

Created following Brainstorm Option O1 (`O1-Speed`) and Manager approval; claimed from `tasks/backlog/` into `tasks/in-progress/` via `claim_next`.

- **Server DNS speed (`mihomo/render-mihomo-config.sh`, `mihomo/config.example.yaml`):** Switched `default-nameserver`, `nameserver`, `direct-nameserver`, and `proxy-server-nameserver` to plain UDP `[1.1.1.1, 1.0.0.1, 8.8.8.8]` across all presets (`full`, `proton`, `warp`, `split`) to eliminate idle HTTP/2 TLS wake-up spikes while retaining `redir-host`, `arc` cache, `ipv6: true`, `ipv6-timeout: 300`, `'+.ts.net': '100.100.100.100'`, and coupled `disable-qtype-65`.
- **Probe hardening (`mihomo/probe-mihomo.sh`):** Replaced regex-based DNS checks with `_dns_check()`, using Python `ipaddress` to require real global public IPv4/IPv6 answers (rejecting `198.18.0.0/15`, `100.64.0.0/10`, private, loopback, link-local, multicast, ULA, and empty responses) and report `dig` query time in ms (warning only when `> 500ms`).
- **Client anti-hijack (`ts-relay/clients/mihomo-tailscale.yaml`):** Kept `tun.dns-hijack` (`any:53`, `tcp://any:53`) as a local anti-leak trap (documented inline), kept `prefer-h3: false` per official Mihomo `respect-rules: true` guidance, kept IP-only `default-nameserver: [178.22.122.100, 185.51.200.2]` protected by TLS cert verification, switched `proxy-server-nameserver`, `direct-nameserver`, `rule-set:ir`, and `+.tailscale.com` to `'https://free.shecan.ir/dns-query#direct'`, and removed all four dead Electro DNS bypass entries (`78.157.42.100/32`, `78.157.42.101/32`).
- **Living docs & changelog:** Updated `mihomo/README.md`, appended `ADR-020` to `mihomo/DECISIONS.md`, updated `ts-relay/README.md` and `ts-relay/SETUP.md`, appended `ADR-007` to `ts-relay/DECISIONS.md`, and appended under `CHANGELOG.md` `## [Unreleased]` -> `### Changed` via Parse-Then-Append (no duplicate section headers).
- **Manager post-closure steps (not run by Hands):** (1) Run `sudo PRESET=proton bash mihomo/install-service.sh` and `sudo PRESET=proton bash mihomo/probe-mihomo.sh` on the VPS; (2) Reload `ts-relay/clients/mihomo-tailscale.yaml` on the phone client (keeping on-device `auth-key`).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index cd878c2..8315970 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -54,6 +54,7 @@
 - IPv6 preference (ADR-016): `ip-version: ipv6-prefer` on every outbound we control (client `tailscale`; server `via-proton`, `via-warp`, `via-physical`, `via-tailscale`, and the `free-nl` provider override); `dual` races families and usually picks IPv4. The probe now asserts that the AI and default egress report IPv6 without forcing `curl -6`.
 - Dual-stack dial (ADR-017): those same outbounds use `ip-version: dual`. Full IPv6 support stays on. The probe still requires forced IPv6 egress, and a plain request may report IPv4 or IPv6.
 - Client DNS and direct path (`ts-relay/` ADR-005): foreign lookups use Cloudflare DoH over IPv4 and IPv6 through `#tailscale`; Iranian bootstrap and DIRECT lookups stay on the Iranian UDP resolvers; `rule-set:ir` returns real addresses; client direct rules use outbound `direct` with `ip-version: dual`. Server and client DNS set `ipv6-timeout: 300` so AAAA is not dropped after the default 100ms wait.
+- Task 13 (`mihomo/` and `ts-relay/` DNS speed & anti-hijack, server ADR-020 / client ADR-007): switched server Mihomo DNS lists in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` to plain UDP `1.1.1.1`/`1.0.0.1`/`8.8.8.8` (retaining `redir-host`, `arc`, and full IPv6), added `_dns_check` public-IP validation and `dig` ms timing readout to `mihomo/probe-mihomo.sh`, hardened `ts-relay/clients/mihomo-tailscale.yaml` with encrypted `https://free.shecan.ir/dns-query#direct` for direct/IR/Tailscale bootstrap while keeping `tun.dns-hijack` as local anti-leak protection, removed four dead Electro DNS bypass entries (`78.157.42.100/101`), and synced slice docs.

 ### Removed

diff --git a/mihomo/DECISIONS.md b/mihomo/DECISIONS.md
index 602c084..5db0e04 100644
--- a/mihomo/DECISIONS.md
+++ b/mihomo/DECISIONS.md
@@ -361,3 +361,16 @@ ships a release containing the fix, then pin that release instead.

 **Consequences:** Operators can preview, deploy, and probe any of the four presets with a single `PRESET=...` env var (`sudo PRESET=proton bash mihomo/install-service.sh` and `PRESET=proton bash mihomo/probe-mihomo.sh`), keeping fast `ADR-011` DNS and proven IPv6 `AAAA` resolution everywhere. Rollback: `sudo PRESET=full bash mihomo/install-service.sh`, or revert the commit and re-run `install-service.sh`.

+## ADR-020 (2026-12-25): Server DNS moves from HTTP/2 DoH to plain UDP (1.1.1.1, 1.0.0.1, 8.8.8.8)
+
+**Status:** Accepted (Manager-approved Option O1-Speed; updates ADR-011 transport while retaining `redir-host`, `arc` cache, and full IPv6).
+
+**Context:** Live `dig @1.1.1.1` benchmarks on the FR VPS on `2026-12-25` showed current `ADR-011` HTTP/2 DoH (`https://1.1.1.1/dns-query`, `https://1.0.0.1/dns-query`) incurring a `78 ms` cold TLS/H2 wake-up spike (`kernel.org A`), `3–14 ms` warm-connection cold lookups, and a `24 ms` reconnect outlier on `freebsd.org A` (warm ARC cache hits: `0 ms`). Meanwhile `default-nameserver`, `direct-nameserver`, and `proxy-server-nameserver` already used plaintext UDP `1.1.1.1`/`1.0.0.1`. The Manager prioritized maximum DNS speed (`Brainstorm O1`, tradeoff `T1`).
+
+**Decision:**
+- Switch server `dns.nameserver`, `default-nameserver`, `direct-nameserver`, and `proxy-server-nameserver` in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` to plain UDP `[1.1.1.1, 1.0.0.1, 8.8.8.8]` across all presets (`full`, `proton`, `warp`, `split`), providing zero TLS handshake stalls and multi-provider Cloudflare + Google failover.
+- Retain `enhanced-mode: redir-host`, `cache-algorithm: arc`, `ipv6: true`, `ipv6-timeout: 300`, `nameserver-policy: {'+.ts.net': '100.100.100.100'}`, `direct-nameserver-follow-policy: false`, and preset-coupled `disable-qtype-65` unchanged so `blowsh` SSRF safety and 100% IPv6 remain intact.
+- Extend `mihomo/probe-mihomo.sh` (`_dns_check`) to validate real global public IPv4/IPv6 answers and print measured `dig` query time in milliseconds (warning if `> 500 ms`).
+
+**Consequences:** Eliminates idle TLS/H2 wake-up spikes on cold lookups while keeping `0 ms` ARC cache hits and multi-provider resilience. Trade-off: VPS-to-Cloudflare/Google DNS queries traverse the FR datacenter uplink unencrypted. Apply live with `sudo PRESET=proton bash mihomo/install-service.sh` and `sudo PRESET=proton bash mihomo/probe-mihomo.sh`. Rollback: restore `https://1.1.1.1/dns-query` and `https://1.0.0.1/dns-query` in `render-mihomo-config.sh` and re-run `install-service.sh`.
+
diff --git a/mihomo/README.md b/mihomo/README.md
index 4b73a8b..2eb4fe1 100644
--- a/mihomo/README.md
+++ b/mihomo/README.md
@@ -7,7 +7,7 @@
 Domain/SNI-based routing as the only routing brain. Kernel IP routing cannot
 express "AI services behind Cloudflare → Proton" without swallowing whole
 CDN ranges. Mihomo TUN intercepts host traffic, matches domains (redir-host
-real-IP DNS over Cloudflare DoH + TLS/QUIC/HTTP sniffing), and exits through:
+real-IP DNS over plain UDP 1.1.1.1/1.0.0.1/8.8.8.8 (ADR-020) + TLS/QUIC/HTTP sniffing), and exits through:

 - `via-proton` — native userspace WireGuard to Proton (US), keys from
   `/etc/wireguard/proton.conf` at render time.
@@ -45,14 +45,14 @@ Dry-runs are always masked.

 ## Presets (ADR-019)

-`PRESET=full|proton|warp|split` (default `full`) selects the server routing shape. `ADR-011` direct Cloudflare DoH (`redir-host`) and full IPv6 stay unchanged on every preset.
+`PRESET=full|proton|warp|split` (default `full`) selects the server routing shape. `ADR-020` plain UDP (`redir-host` + ARC) and full IPv6 stay unchanged on every preset.

 | Preset | Outbounds | Split rules | `ADS_BLOCK_ENABLED` default | Sniffer | DNS |
 |---|---|---|---|---|---|
-| `full` (default) | `via-proton`, `via-warp`, `via-free-nl` | ads `REJECT`, AI/Google/Spotify → `via-proton`, porn/torrent → `via-free-nl`, `MATCH,via-warp` | `1` | on | ADR-011 kept |
-| `proton` | `via-proton` | none (`MATCH,via-proton`) | `0` (opt-in `1`) | off unless ads `1` | ADR-011 kept |
-| `warp` | `via-warp` | none (`MATCH,via-warp`) | `0` (opt-in `1`) | off unless ads `1` | ADR-011 kept |
-| `split` | `via-proton`, `via-warp` | ads `REJECT`, AI/Google/Spotify → `via-proton`, `MATCH,via-warp` (no Free-NL) | `1` | on | ADR-011 kept |
+| `full` (default) | `via-proton`, `via-warp`, `via-free-nl` | ads `REJECT`, AI/Google/Spotify → `via-proton`, porn/torrent → `via-free-nl`, `MATCH,via-warp` | `1` | on | ADR-020 UDP |
+| `proton` | `via-proton` | none (`MATCH,via-proton`) | `0` (opt-in `1`) | off unless ads `1` | ADR-020 UDP |
+| `warp` | `via-warp` | none (`MATCH,via-warp`) | `0` (opt-in `1`) | off unless ads `1` | ADR-020 UDP |
+| `split` | `via-proton`, `via-warp` | ads `REJECT`, AI/Google/Spotify → `via-proton`, `MATCH,via-warp` (no Free-NL) | `1` | on | ADR-020 UDP |

 Every preset keeps the 11 infrastructure guards, Docker bridge capture, and `cloudflared` UID exclusion.

diff --git a/mihomo/config.example.yaml b/mihomo/config.example.yaml
index 837abd9..cf6e8fc 100644
--- a/mihomo/config.example.yaml
+++ b/mihomo/config.example.yaml
@@ -49,15 +49,16 @@ dns:
   ipv6-timeout: 300
   cache-algorithm: arc
   enhanced-mode: redir-host
-  default-nameserver: [1.1.1.1, 1.0.0.1]
+  default-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
   nameserver-policy:
     '+.ts.net': '100.100.100.100'
   nameserver:
-    - https://1.1.1.1/dns-query
-    - https://1.0.0.1/dns-query
-  direct-nameserver: [1.1.1.1, 1.0.0.1]
+    - 1.1.1.1
+    - 1.0.0.1
+    - 8.8.8.8
+  direct-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
   direct-nameserver-follow-policy: false
-  proxy-server-nameserver: [1.1.1.1, 1.0.0.1]
+  proxy-server-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
   disable-qtype-65: true

 proxies:
diff --git a/mihomo/probe-mihomo.sh b/mihomo/probe-mihomo.sh
index 48e5ced..5f8fe12 100755
--- a/mihomo/probe-mihomo.sh
+++ b/mihomo/probe-mihomo.sh
@@ -142,21 +142,66 @@ case "$PRESET" in
     ;;
 esac

-echo "== Real-IP DNS (redir-host, no fake-ip) =="
-# Verify Mihomo returns real public IPv4/IPv6 answers (never fake-ip or private/ULA
-# ranges that trigger SSRF guards in host tools such as blowsh). See ADR-011.
-_dns4="$(dig +short +time=5 @1.1.1.1 ipleak.net A 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | head -1 || true)"
-if [ -n "$_dns4" ] && ! printf '%s\n' "$_dns4" | grep -qE '^(10\.|127\.|172\.(1[6-9]|2[0-9]|3[01])\.|192\.168\.|198\.18\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.)'; then
-  pass "real IPv4 DNS via redir-host (ipleak.net -> $_dns4)"
-else
-  fail "expected real public IPv4 for ipleak.net, got '${_dns4:-empty}'"
-fi
-_dns6="$(dig +short +time=5 @1.1.1.1 ipleak.net AAAA 2>/dev/null | grep ':' | head -1 || true)"
-if [ -n "$_dns6" ] && ! printf '%s\n' "$_dns6" | grep -qiE '^(fc|fd|fe80:|::1$)'; then
-  pass "real IPv6 DNS via redir-host (ipleak.net -> $_dns6)"
-else
-  fail "expected real global IPv6 for ipleak.net, got '${_dns6:-empty}'"
-fi
+echo "== Real-IP DNS (redir-host, no fake-ip, ADR-011/020) =="
+# Verify Mihomo returns real public IPv4/IPv6 answers (never fake-ip, CGNAT,
+# private, or ULA ranges that trigger SSRF guards in tools such as blowsh)
+# and report measured dig query latency in milliseconds (warn only if >500ms).
+_dns_check() {
+  local host="$1" rtype="$2" raw_out="$3"
+  local family="IPv4"
+  if [ "$rtype" = "AAAA" ]; then family="IPv6"; fi
+  local parsed ip ms
+  if parsed="$(DIG_OUT="$raw_out" RTYPE="$rtype" python3 - <<'PY'
+import ipaddress, os, re, sys
+rtype = os.environ["RTYPE"].upper()
+want_ver = 4 if rtype == "A" else 6
+text = os.environ.get("DIG_OUT", "")
+m_qt = re.search(r";;\s*Query time:\s*(\d+)\s*msec", text)
+ms = int(m_qt.group(1)) if m_qt else -1
+fake_net = ipaddress.ip_network("198.18.0.0/15")
+cgnat_net = ipaddress.ip_network("100.64.0.0/10")
+found_ip = ""
+first_bad = ""
+for line in text.splitlines():
+    s = line.strip()
+    if not s or s.startswith(";"):
+        continue
+    parts = s.split()
+    if len(parts) >= 5 and parts[3].upper() == rtype:
+        try:
+            addr = ipaddress.ip_address(parts[4])
+        except ValueError:
+            continue
+        if addr.version != want_ver:
+            continue
+        is_blocked_v4 = addr.version == 4 and (addr in fake_net or addr in cgnat_net)
+        if addr.is_global and not addr.is_private and not addr.is_multicast and not is_blocked_v4:
+            found_ip = addr.compressed
+            break
+        if not first_bad:
+            first_bad = addr.compressed
+if found_ip:
+    print(f"{found_ip} {ms}")
+    raise SystemExit(0)
+print(first_bad or "empty")
+raise SystemExit(1)
+PY
+  )"; then
+    read -r ip ms <<<"$parsed"
+    local ms_label="unknown"
+    if [ "$ms" -ge 0 ]; then ms_label="${ms}ms"; fi
+    pass "real $family DNS via redir-host ($host -> $ip, $ms_label)"
+    if [ "$ms" -gt 500 ]; then
+      warn "DNS query for $host $rtype took ${ms}ms (>500ms)"
+    fi
+  else
+    fail "expected real public $family for $host, got '${parsed:-empty}'"
+  fi
+}
+_dns4_raw="$(dig +noall +answer +stats +time=5 @1.1.1.1 ipleak.net A 2>/dev/null || true)"
+_dns_check "ipleak.net" "A" "$_dns4_raw"
+_dns6_raw="$(dig +noall +answer +stats +time=5 @1.1.1.1 ipleak.net AAAA 2>/dev/null || true)"
+_dns_check "ipleak.net" "AAAA" "$_dns6_raw"

 echo "== Egress: default path (preset=$PRESET) =="
 TRACE="$(curl -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
diff --git a/mihomo/render-mihomo-config.sh b/mihomo/render-mihomo-config.sh
index 22a6df1..4f4232d 100755
--- a/mihomo/render-mihomo-config.sh
+++ b/mihomo/render-mihomo-config.sh
@@ -385,7 +385,9 @@ sniffer:
   enable: false
 SNIFFER_OFF_EOF
   fi
-  # ADR-011 direct Cloudflare DoH stays identical across every preset.
+  # ADR-020 (updating ADR-011 transport): plain UDP Cloudflare + Google DNS
+  # removes idle TLS/H2 wake-up spikes while retaining redir-host, ARC cache,
+  # and full IPv6 AAAA resolution across every preset.
   # disable-qtype-65 couples to the same domain-rule gate as the sniffer.
   cat <<YAML_EOF

@@ -395,15 +397,16 @@ dns:
   ipv6-timeout: 300
   cache-algorithm: arc
   enhanced-mode: redir-host
-  default-nameserver: [1.1.1.1, 1.0.0.1]
+  default-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
   nameserver-policy:
     '+.ts.net': '100.100.100.100'
   nameserver:
-    - https://1.1.1.1/dns-query
-    - https://1.0.0.1/dns-query
-  direct-nameserver: [1.1.1.1, 1.0.0.1]
+    - 1.1.1.1
+    - 1.0.0.1
+    - 8.8.8.8
+  direct-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
   direct-nameserver-follow-policy: false
-  proxy-server-nameserver: [1.1.1.1, 1.0.0.1]
+  proxy-server-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
   disable-qtype-65: $DISABLE_QTYPE_65

 proxies:
diff --git a/ts-relay/DECISIONS.md b/ts-relay/DECISIONS.md
index 965a406..ee2e870 100644
--- a/ts-relay/DECISIONS.md
+++ b/ts-relay/DECISIONS.md
@@ -48,3 +48,15 @@
 - **Consequences:** Iranian and global ads are blocked on the client before Iranian direct bypass, `clients/mihomo-tailscale.yaml` remains unchanged (zero forced phone reload; passes non-root `mihomo -t`), and `bindhosts` stays custom-rules-only.
 - **Rollback:** Remove the `category-ads-all` rule-provider and `RULE-SET,category-ads-all,REJECT` rule from `clients/mihomo-tailscale.yaml` and reload the config on the client device.

+## [2026-12-25] ADR-007: Client anti-DNS-hijack hardening via encrypted Shecan DoH and dead Electro cleanup
+
+- **Context:** Task 13 audited `clients/mihomo-tailscale.yaml` for Iranian ISP DNS hijacking (`10.10.34.x` poisoning on plaintext UDP/53). Foreign DNS was already protected via Cloudflare DoH `#tailscale` and local `tun.dns-hijack`, but `direct-nameserver`, `proxy-server-nameserver`, `rule-set:ir`, and `+.tailscale.com` still sent plaintext UDP/53 to `178.22.122.100` / `185.51.200.2`, exposing Iranian lookups and daily `raw.githubusercontent.com` rule-provider refreshes to ISP interception. Additionally, four dead Electro DNS bypass entries (`78.157.42.100/32`, `78.157.42.101/32`) remained in `route-exclude-address` and `rules:`. Live verification on `2026-12-25` confirmed `403.online`, `radar.game`, `begzar.ir`, and `electrotm.org` DNS endpoints are unresolvable or retired, while `https://free.shecan.ir/dns-query` is live over HTTP/2 with valid TLS (`ssl_verify=0`) and returns RFC 8484 answers matching Cloudflare on `digikala.com`, `shaparak.ir`, and `raw.githubusercontent.com` with zero poisoning or rewrites.
+- **Decision:**
+  - Keep `tun.dns-hijack: [any:53, tcp://any:53]` active as the mandatory local anti-leak guard trapping plaintext port-53 app queries into Mihomo's encrypted DNS engine (`Brainstorm T4`).
+  - Keep `prefer-h3: false` per official Mihomo `respect-rules: true` guidance.
+  - Keep `default-nameserver: [178.22.122.100, 185.51.200.2]` as the required IP-only bootstrap for `free.shecan.ir` (TLS certificate verification cryptographically rejects spoofed `10.10.34.x` answers).
+  - Switch `proxy-server-nameserver`, `direct-nameserver`, `nameserver-policy["rule-set:ir"]`, and `nameserver-policy["+.tailscale.com"]` exclusively to `'https://free.shecan.ir/dns-query#direct'` (`#direct` prevents cold-boot deadlocks under `respect-rules: true` before `ir.txt` is loaded; `Brainstorm T2/T3`).
+  - Remove all four dead Electro DNS lines (`78.157.42.100/32`, `78.157.42.101/32`) from `route-exclude-address` and `rules:`.
+- **Consequences:** Zero operational DNS queries leave the phone over plaintext UDP/53, Iranian banks/CDNs keep accurate Iranian PoP answers, and `rule-providers` refreshes stay encrypted over direct egress. If `free.shecan.ir` HTTPS has an outage, Iranian/direct lookups fail closed rather than leaking to ISP UDP/53 while foreign `#tailscale` DoH remains unaffected. The phone must reload `clients/mihomo-tailscale.yaml` (preserving on-device `auth-key`).
+- **Rollback:** Restore `[178.22.122.100, 185.51.200.2]` in `clients/mihomo-tailscale.yaml` and reload the config on the phone client.
+
diff --git a/ts-relay/README.md b/ts-relay/README.md
index 34af994..ee2a227 100644
--- a/ts-relay/README.md
+++ b/ts-relay/README.md
@@ -5,7 +5,7 @@ TLS SNI relay for `*.tailscale.com` plus the phone-side Tailscale Mihomo client
 ## Duties

 - `ts-sni-relay.py` + `ts-sni-relay.service` + `install.sh`: hardened dual-stack SNI relay on `:443` running as unprivileged user `ts-relay` (`CAP_NET_BIND_SERVICE`, no TLS termination, strict `*.tailscale.com` validation; reply-path routing owned by Mihomo `SRC-PORT,443,via-physical`, ADR-003).
-- `clients/mihomo-tailscale.yaml`: phone-side Mihomo config routing foreign traffic via the Tailscale exit-node, rejecting Persian and global ads via `Chocolate4U/Iran-clash-rules` `category-ads-all` ahead of Iranian direct rules (ADR-006), and bypassing Iranian traffic through outbound `direct` (`ip-version: dual`). Foreign DNS uses Cloudflare DoH through `#tailscale`; Iranian DNS stays on the local UDP resolvers (ADR-005).
+- `clients/mihomo-tailscale.yaml`: phone-side Mihomo config routing foreign traffic via the Tailscale exit-node, rejecting Persian and global ads via `Chocolate4U/Iran-clash-rules` `category-ads-all` ahead of Iranian direct rules (ADR-006), and bypassing Iranian traffic through outbound `direct` (`ip-version: dual`). Foreign DNS uses Cloudflare DoH through `#tailscale` (ADR-005); Iranian and direct DNS use encrypted `https://free.shecan.ir/dns-query#direct` with `tun.dns-hijack` trapping app port-53 leaks (ADR-007).
 - `clients/mihomo-tailscale.service` + `clients/install-client-service.sh`: optional systemd unit/installer for running that client config on a Linux host (repo-only; not for the exit-node host or phones).
 - `SETUP.md`: reproducible setup guide for the relay, phone hosts (`bindhosts`), and client config.

@@ -19,7 +19,7 @@ TLS SNI relay for `*.tailscale.com` plus the phone-side Tailscale Mihomo client
 - `clients/install-client-service.sh` — root install to `/etc/mihomo-client`: keeps an existing config/secrets, refuses the auth-key placeholder, validates with `mihomo -t`, validate-only unless `ENABLE_MIHOMO_CLIENT=1`.
 - `clients/ruleset/.gitkeep` — rule-provider cache dir (downloaded at runtime, never committed).
 - `SETUP.md` — setup guide (this layout).
-- `DECISIONS.md` — ADR-001 import, ADR-002 scope split, ADR-003 unprivileged relay hardening & Xray cleanup, ADR-004 optional Linux client service, ADR-005 dual-stack client DNS, ADR-006 client ad-blocking verification.
+- `DECISIONS.md` — ADR-001 import, ADR-002 scope split, ADR-003 unprivileged relay hardening & Xray cleanup, ADR-004 optional Linux client service, ADR-005 dual-stack client DNS, ADR-006 client ad-blocking verification, ADR-007 client anti-DNS-hijack hardening.

 ## Key Risks & Invariants

diff --git a/ts-relay/SETUP.md b/ts-relay/SETUP.md
index c8b0aff..ae9a714 100644
--- a/ts-relay/SETUP.md
+++ b/ts-relay/SETUP.md
@@ -54,8 +54,8 @@ Because `tsnet` inside Mihomo uses the phone's OS DNS (`/system/etc/hosts`), poi
 ## 3. Client (`clients/mihomo-tailscale.yaml`)

 - **TUN + IPv6:** `stack: mixed`, `auto-route: true`, `strict-route: true`, `mtu: 9000`, `route-address: [0.0.0.0/1, 128.0.0.0/1, ::/0]`.
-- **Exclusions (`route-exclude-address`):** Iranian DNS IPs, `192.200.0.0/24` (Tailscale control-plane), and `194.76.154.73/32` (SNI forwarder).
-- **Iran DNS optimization:** `enhanced-mode: fake-ip`, `dns.ipv6: true`, `ipv6-timeout: 300`, `respect-rules: true`, `use-system-hosts: false`. Iranian UDP DNS (`178.22.122.100`, `185.51.200.2`) stays on `default-nameserver`, `direct-nameserver`, `proxy-server-nameserver`, `rule-set:ir`, and `+.tailscale.com`, so bootstrap and Iranian DIRECT answers stay local. Foreign `nameserver` queries use Cloudflare DoH over IPv4 and IPv6, pinned with `#tailscale`. `+.ts.net` uses `ts://tailscale`. `rule-set:ir` is also in `fake-ip-filter`, so Iranian DIRECT gets real A and AAAA.
+- **Exclusions (`route-exclude-address`):** Shecan bootstrap IPs (`178.22.122.100/32`, `185.51.200.2/32`), `192.200.0.0/24` (Tailscale control-plane), and `194.76.154.73/32` (SNI forwarder).
+- **Iran DNS optimization:** `tun.dns-hijack: [any:53, tcp://any:53]` stays enabled as a local anti-leak trap blocking plaintext port-53 leaks to Iranian ISPs; `default-nameserver` keeps IP-only Shecan bootstrap (`178.22.122.100`, `185.51.200.2`, protected by TLS certificate verification on `free.shecan.ir`); `proxy-server-nameserver`, `direct-nameserver`, `rule-set:ir`, and `+.tailscale.com` use encrypted `https://free.shecan.ir/dns-query#direct` (no plaintext UDP/53, no cold-boot deadlock under `respect-rules: true`); `prefer-h3` stays `false`; foreign `nameserver` uses Cloudflare DoH v4+v6 `#tailscale`; `+.ts.net` uses `ts://tailscale`; `rule-set:ir` stays in `fake-ip-filter` for real A/AAAA.
 - **Direct outbound:** built-in `DIRECT` cannot be overridden (`proxy DIRECT is the duplicate name`). The client uses `direct` (`type: direct`, `ip-version: dual`) for Iranian and bootstrap traffic.
 - **Rules:** Iranian DNS direct -> `private` direct -> `category-ads-all` reject (`Chocolate4U/Iran-clash-rules`, Persian plus global ads, placed ahead of Iranian direct rules so Iranian ads do not bypass into `direct`; keeps `bindhosts` custom-rules-only) -> `ir` / `ircidr` direct -> `MATCH,PROXY` (`tailscale` exit-node).

diff --git a/ts-relay/clients/mihomo-tailscale.yaml b/ts-relay/clients/mihomo-tailscale.yaml
index 04298c8..a7159ad 100644
--- a/ts-relay/clients/mihomo-tailscale.yaml
+++ b/ts-relay/clients/mihomo-tailscale.yaml
@@ -49,6 +49,8 @@ tun:
   stack: mixed
   auto-route: true
   auto-detect-interface: true
+  # Local anti-leak guard: trap plaintext app port-53 traffic into Mihomo's
+  # encrypted DNS engine so Iranian ISPs cannot hijack UDP/TCP :53 (ADR-007).
   dns-hijack:
     - any:53
     - tcp://any:53
@@ -63,10 +65,8 @@ tun:
     - 128.0.0.0/1
     - ::/0
   route-exclude-address:
-    - 178.22.122.100/32   # Iranian DNS - direct
-    - 185.51.200.2/32
-    - 78.157.42.100/32
-    - 78.157.42.101/32
+    - 178.22.122.100/32   # Shecan DNS bootstrap IP - direct
+    - 185.51.200.2/32     # Shecan DNS bootstrap IP - direct
     - 192.200.0.0/24      # Tailscale control-plane (hosts-pinned) - never via TUN
     - 194.76.154.73/32    # SNI forwarder (clean IP) - direct, never via TUN/Tailscale

@@ -94,26 +94,22 @@ dns:
     - 'time.*'
     - 'ntp.*'
   respect-rules: true
-  default-nameserver:
-    - 178.22.122.100
-    - 185.51.200.2
-  proxy-server-nameserver: # bootstrap before the exit node is up; UDP only in Iran
-    - 178.22.122.100
-    - 185.51.200.2
-  direct-nameserver:
+  default-nameserver:       # IP-only bootstrap for free.shecan.ir; TLS cert verification blocks ISP 10.10.34.x spoofing (ADR-007)
     - 178.22.122.100
     - 185.51.200.2
+  proxy-server-nameserver:  # encrypted DoH pinned #direct before exit node is up (no plaintext UDP/53, ADR-007)
+    - 'https://free.shecan.ir/dns-query#direct'
+  direct-nameserver:        # encrypted DoH pinned #direct for direct exits and rule-providers (no plaintext UDP/53, ADR-007)
+    - 'https://free.shecan.ir/dns-query#direct'
   direct-nameserver-follow-policy: false
   disable-qtype-65: true   # strip HTTPS/SVCB (ECH params) so SNI stays visible for routing (matches VPS)
   nameserver-policy:
-    "rule-set:ir":
-      - 178.22.122.100
-      - 185.51.200.2
-    "+.ts.net":           # MagicDNS via Tailscale outbound
+    "rule-set:ir":          # encrypted Iranian DoH prevents ISP UDP/53 hijacking while preserving IR bank/CDN PoPs
+      - 'https://free.shecan.ir/dns-query#direct'
+    "+.ts.net":             # MagicDNS via Tailscale outbound
       - ts://tailscale
-    "+.tailscale.com":
-      - 178.22.122.100
-      - 185.51.200.2
+    "+.tailscale.com":      # encrypted direct lookup for Tailscale subdomains not covered by hosts:
+      - 'https://free.shecan.ir/dns-query#direct'
   nameserver:
     - 'https://1.1.1.1/dns-query#tailscale'
     - 'https://1.0.0.1/dns-query#tailscale'
@@ -186,8 +182,6 @@ rule-providers:
 rules:
   - IP-CIDR,178.22.122.100/32,direct,no-resolve
   - IP-CIDR,185.51.200.2/32,direct,no-resolve
-  - IP-CIDR,78.157.42.100/32,direct,no-resolve
-  - IP-CIDR,78.157.42.101/32,direct,no-resolve
   - IP-CIDR,192.200.0.0/24,direct,no-resolve   # Tailscale control-plane range (hosts-pinned)
   - IP-CIDR,194.76.154.73/32,direct,no-resolve  # SNI forwarder - must stay DIRECT (no chicken-egg via Tailscale)
   - RULE-SET,private,direct,no-resolve
```
<!-- END_GIT_DIFF -->
