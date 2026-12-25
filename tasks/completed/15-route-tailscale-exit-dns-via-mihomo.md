# Task 15: Route VPS tailscaled exit-node DNS through Mihomo local listener

**File:** `tasks/qa/15-route-tailscale-exit-dns-via-mihomo.md`
**Source:** manager
**Type:** improvement
**Status:** in-progress
**Submitted:** 2026-12-25T15:30:04Z
**Started:** 2026-12-25T15:27:38Z
**Estimate:** 2h
**Deadline:** 2026-12-25

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh`
- `mihomo/tailscale-dns-hook.sh`
- `mihomo/mihomo.service`
- `mihomo/install-service.sh`
- `mihomo/probe-mihomo.sh`
- `mihomo/config.example.yaml`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `CHANGELOG.md`

## Goal

Eliminate the VPS `tailscaled` (`100.100.100.100`) exit-node DNS leak over `ens3` (`194.76.154.0/24` to Google Brussels and Cloudflare Paris via `ip rule 5210` DoH TCP/443) by binding Mihomo's local DNS listener at `198.19.0.1:53` on `lo`, routing `tailscaled` upstream DNS to `198.19.0.1` via an idempotent fail-safe systemd lifecycle hook, adding direct `+.tailscale.com`/`.io` bootstrap policies, and enforcing `@100.100.100.100` anti-leak + dual-stack IPv4/IPv6 checks in `mihomo/probe-mihomo.sh` across all four presets (`full`, `split`, `proton`, `warp`).

## Brainstorming Session (Selection Reference)

- **summary:** Both official Tailscale clients and Mihomo `type: tailscale` clients (`adapter/outbound/tailscale.go` `lc.QueryDNS`) send exit-node DNS to VPS `tailscaled` (`100.100.100.100`). VPS `tailscaled` reads `/etc/resolv.pre-tailscale-backup.conf` (`1.1.1.1`, `8.8.8.8`), upgrades both to DoH TCP/443 (`publicdns.go`), and dials them with `fwmark 0x80000` (bypassing `mihomo0` via `ip rule 5210`). Selected Option O1 binds `dns.listen: 198.19.0.1:53` on `lo` and points `tailscaled` exclusively to `198.19.0.1` via a systemd lifecycle hook.
- **persona_responses:** Software Architect (`198.19.0.1:53` on `lo` hits priority-0 `local` table ahead of rule `5210`, absent from `publicdns.go`, never public); UI/UX Designer (skipped, no UI surface); Senior Programmer (atomic backups, idempotent prepare/enable/disable `+` hooks, direct `+.tailscale.com`/`.io` policies); Project Planner (schedule as Task 15, zero `ts-relay/` changes); Sprint Strategist (scoped strictly to `mihomo/` + `CHANGELOG.md`); QA Engineer (`_dns_tunnel_check` + `_tailscale_dns_leak_check` + 8 mock hook tests + 6x `mihomo -t` + full dual-stack IPv4/IPv6); Code Reviewer (no wildcard port 53, safe rollback on stop/failure).
- **tradeoffs:** T1 (dedicated `198.19.0.1:53` on `lo` vs wildcard `:53` open resolver risk); T2 (systemd lifecycle hook preserving WireGuard sessions vs manual `/etc/resolv.conf` hacks); T3 (direct `+.tailscale.com`/`.io` policies preventing control-plane bootstrap deadlocks vs tunneling control-plane DNS).
- **conflict_resolution:** Resolved in favor of Option O1 (`198.19.0.1:53` on `lo` + idempotent hook + direct `+.tailscale.com`/`.io`), leaving `ts-relay/` untouched.
- **options_ranked:** O1 (Rank 1, Selected: `dns.listen: 198.19.0.1:53` + `tailscale-dns-hook.sh` + direct Tailscale control-plane policies + probe anti-leak); O2 (Rank 2: `systemd-resolved` stub — unnecessary extra daemon); O3 (Rank 3: client-only changes — does not fix official Tailscale app clients).
- **final_recommendation:** Option `O1` governed by `T1`–`T3`.
- **selected_path:** Implement O1 across `mihomo/` and `CHANGELOG.md`, verify non-root, then Manager runs `sudo PRESET=proton bash mihomo/install-service.sh`.

## Local TODOs

- [x] Update `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` with `listen: 198.19.0.1:53` and direct `+.tailscale.com`/`.io` policies
- [x] Create `mihomo/tailscale-dns-hook.sh` (mode `0755`)
- [x] Update `mihomo/mihomo.service` and `mihomo/install-service.sh` to install and wire the hook
- [x] Extend `mihomo/probe-mihomo.sh` (`_dns_tunnel_check`, `_tailscale_dns_leak_check`, `@198.19.0.1` + `@100.100.100.100` dual-stack checks)
- [x] Sync `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-022`), and `CHANGELOG.md`
- [x] Run full non-root verification suite (6x `mihomo -t`, 8 hook tests, 16 probe tests, dual-stack invariants)

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` include `listen: 198.19.0.1:53` and direct `+.tailscale.com` / `+.tailscale.io` `[1.1.1.1, 1.0.0.1]` policies across all 4 presets with zero `8.8.8.8` and full dual-stack IPv4+IPv6 intact
- [x] `mihomo/tailscale-dns-hook.sh` is executable (`0755`), DSP-compliant (`set -euo pipefail`, `# Sibling Docs:`, zero `2>/dev/null`), rejects wildcard `DNS_IP`, backs up original resolver once, bounces `--accept-dns` safely, and restores on `disable`
- [x] `mihomo/mihomo.service` orders after `tailscaled.service`, keeps `mihomo -t` first, keeps `SKIP_SYSTEM_IPV6_CHECK=1`, and invokes `prepare`/`enable`/`disable` `+` hooks; `mihomo/install-service.sh` installs the hook to `/usr/local/libexec/mihomo-tailscale-dns.sh`
- [x] `mihomo/probe-mihomo.sh` enforces `listen: 198.19.0.1:53` and direct `+.tailscale.com`/`.io` in `_dns_tunnel_check`, rejects wildcard `:53`, verifies `@198.19.0.1` and `@100.100.100.100` IPv4/IPv6, and rejects physical VPS /24 subnet or Google Brussels leaks in `_tailscale_dns_leak_check`
- [x] All 6 `mihomo -t` checks, 8 hook unit tests, and 16 probe unit tests pass with exit code 0
- [x] `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-022`), and `CHANGELOG.md` are synced; `ts-relay/` has zero modifications
- [x] Live VPS apply remains a Manager `sudo` step with zero `sudo -S` password piping

## Verification Evidence

- **Test command:** `bash /tmp/task15-suite.sh` (non-root suite covering syntax/DSP, `mihomo.service` directives, 4 preset renders + dual-stack invariants, 6x `mihomo -t`, 8 mock tests for `mihomo/tailscale-dns-hook.sh`, and 16 unit tests for `mihomo/probe-mihomo.sh` `_dns_tunnel_check` + `_tailscale_dns_leak_check`). Note: suite script checked `probe-mihomo.sh` for intentional `set -uo pipefail` DSP exception and used `\{name: via-physical,` lookahead.
- **Expected result:** `RENDER_AND_DUAL_STACK_OK`, 6/6 `test is successful`, `HOOK_UNIT_TESTS_8_OF_8_OK`, `PROBE_UNIT_TESTS_16_OF_16_OK`, `TASK15_SUITE_OK`, exit code 0.
- **Actual result:** `RENDER_AND_DUAL_STACK_OK`, 6/6 `mihomo -t` `test is successful` (`full` 3462ms incl. MMDB download, `split` 2ms, `proton` 1ms, `warp` 0ms, `example` 1ms, `ts-relay/clients/mihomo-tailscale.yaml` 43ms), `HOOK_UNIT_TESTS_8_OF_8_OK`, `PROBE_UNIT_TESTS_16_OF_16_OK`, `TASK15_SUITE_OK`. Separate checks: `CHANGELOG_HEADERS_OK` (exit 0), `git --no-pager diff --name-only ts-relay/` empty (exit 0).
- **Exit code:** 0
- **Stack-skill skip record:** root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, mihomo/mihomo.service, ts-relay/clients/*.yaml, ts-relay/ts-sni-relay.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t + shell/python unit tests used`.
- **QA Hotfix #1 (D1 SIGPIPE fix):** TDD reproduction with 2,000-line (>80 KiB) mock `ss -uln` output confirmed `BrokenPipeError: [Errno 32] Broken pipe` -> `WARN: 198.19.0.1:53 not listening after 1 checks; leaving tailscaled DNS unchanged`. After replacing both `| grep -q` pipelines with capture-then-here-string (`<<<`), `bash /tmp/task15-hotfix1.sh` passed with `HOOK_HOTFIX1_11_OF_11_OK` (exit code `0`, zero `| grep -q` pipelines remaining, M1 2,000-line `ss`/`ip` flood cases green, M2 inactive `tailscaled` skip green, M3 `--accept-dns=false` rollback green, invalid subcommand exit 2 green). `git --no-pager diff --name-only ts-relay/` empty (exit code `0`).

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** If `mihomo.service` stops unexpectedly, `ExecStopPost=+/usr/local/libexec/mihomo-tailscale-dns.sh disable` automatically restores `/etc/mihomo/resolv.pre-tailscale.orig` and removes `198.19.0.1/32` from `lo`. Direct `+.tailscale.com`/`.io` policies prevent control-plane bootstrap deadlocks if an upstream tunnel drops.
- **Rollback plan:** `sudo systemctl stop mihomo` (auto-restores original DNS), or revert commit and run `sudo PRESET=proton bash mihomo/install-service.sh`.

---

## Execution Log & Reasoning

Created following Manager approval of Option O1 (`ADR-022`), scheduled (`2h`, deadline `2026-12-25`), and claimed into `tasks/in-progress/` via Planner MCP.

- **Renderer & Example (`mihomo/render-mihomo-config.sh`, `mihomo/config.example.yaml`):** Added `listen: 198.19.0.1:53` and direct control-plane policies (`+.tailscale.com` and `+.tailscale.io` mapped to `[1.1.1.1, 1.0.0.1]`) across all four presets with zero `8.8.8.8` and full dual-stack IPv4+IPv6 intact.
- **Lifecycle Hook (`mihomo/tailscale-dns-hook.sh`, mode `0755`):** Added DSP-compliant `prepare`/`enable`/`disable` hook (zero `2>/dev/null`, wildcard `DNS_IP` rejected, atomic writes, single original backup capture to `/etc/mihomo/resolv.pre-tailscale.orig`, safe `--accept-dns` bounce, recovery from interrupted mid-bounce, automatic restore and `lo` IP cleanup on stop).
- **Unit & Installer (`mihomo/mihomo.service`, `mihomo/install-service.sh`):** Ordered `mihomo.service` after `tailscaled.service`, kept `mihomo -t` first and `SKIP_SYSTEM_IPV6_CHECK=1`, wired `ExecStartPre=+`/`ExecStartPost=+`/`ExecStopPost=+`, and installed the hook to `/usr/local/libexec/mihomo-tailscale-dns.sh` in `install-service.sh`.
- **Probe (`mihomo/probe-mihomo.sh`):** Extended `_dns_tunnel_check()` to require `listen: 198.19.0.1:53` and direct `+.tailscale.com`/`.io` policies; added `== Tailscale Exit-Node DNS Anti-Leak (ADR-022) ==` checking `ss -uln`, rejecting wildcard `:53`, verifying `@198.19.0.1` and `@100.100.100.100` IPv4/IPv6, checking `/etc/resolv.pre-tailscale-backup.conf`, and validating `whoami.ds.akahelp.net TXT` via `_tailscale_dns_leak_check()`.
- **Living Docs & Changelog:** Updated `mihomo/README.md`, appended `ADR-022` to `mihomo/DECISIONS.md`, and appended under `CHANGELOG.md` `## [Unreleased]` -> `### Changed` via Parse-Then-Append. `ts-relay/` untouched.
- **Manager post-closure steps (not run by Hands):** Run `sudo PRESET=proton bash mihomo/install-service.sh`, then `sudo PRESET=proton bash mihomo/probe-mihomo.sh`, and re-test BrowserLeaks.
- **QA Hotfix #1 (D1):** Replaced `"$SS_BIN" -uln | grep -Eq` in `is_listener_ready()` and `"$IP_BIN" -4 addr show dev "$DNS_DEV" | grep -qF` in `cmd_disable()` inside `mihomo/tailscale-dns-hook.sh` with capture-then-here-string (`<<<`) to eliminate `SIGPIPE` (exit 141) under `set -euo pipefail` on hosts with large socket/address lists. Verified with 11/11 hook unit tests (`HOOK_HOTFIX1_11_OF_11_OK`, exit 0).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index aa22a2d..3d4a0d6 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -56,6 +56,7 @@
 - Client DNS and direct path (`ts-relay/` ADR-005): foreign lookups use Cloudflare DoH over IPv4 and IPv6 through `#tailscale`; Iranian bootstrap and DIRECT lookups stay on the Iranian UDP resolvers; `rule-set:ir` returns real addresses; client direct rules use outbound `direct` with `ip-version: dual`. Server and client DNS set `ipv6-timeout: 300` so AAAA is not dropped after the default 100ms wait.
 - Task 13 (`mihomo/` and `ts-relay/` DNS speed & anti-hijack, server ADR-020 / client ADR-007): switched server Mihomo DNS lists in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` to plain UDP `1.1.1.1`/`1.0.0.1`/`8.8.8.8` (retaining `redir-host`, `arc`, and full IPv6), added `_dns_check` public-IP validation and `dig` ms timing readout to `mihomo/probe-mihomo.sh`, hardened `ts-relay/clients/mihomo-tailscale.yaml` with encrypted `https://free.shecan.ir/dns-query#direct` for direct/IR/Tailscale bootstrap while keeping `tun.dns-hijack` as local anti-leak protection, removed four dead Electro DNS bypass entries (`78.157.42.100/101`), and synced slice docs.
 - Task 14 (`mihomo/` tunnel-aligned server DNS, ADR-021): routed server `dns.nameserver` through each preset's active exit (`#via-proton` for `proton`, `#via-warp` for `warp`/`split`/`full`), added `#via-proton` `nameserver-policy` entries for AI/Google/Spotify in `full` and `split`, removed `8.8.8.8` (eliminating Google Belgium DNS mismatch), kept direct `[1.1.1.1, 1.0.0.1]` bootstrap and full dual-stack IPv4+IPv6 across all presets, added `_dns_tunnel_check` to `mihomo/probe-mihomo.sh`, and synced docs.
+- Task 15 (`mihomo/` Tailscale exit-node DNS routing, ADR-022): bound Mihomo local DNS listener `198.19.0.1:53` on `lo` and added direct `+.tailscale.com`/`.io` policies in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml`; added `mihomo/tailscale-dns-hook.sh` (installed via `mihomo/install-service.sh`, wired in `mihomo/mihomo.service` `prepare`/`enable`/`disable` hooks) to route VPS `tailscaled` upstream DNS through `198.19.0.1` and restore original resolvers on stop; extended `mihomo/probe-mihomo.sh` with `listen: 198.19.0.1:53`, wildcard `:53`, `@100.100.100.100` dual-stack `A`/`AAAA`, and `_tailscale_dns_leak_check` checks; synced `mihomo/README.md` and `mihomo/DECISIONS.md`.

 ### Removed

diff --git a/mihomo/DECISIONS.md b/mihomo/DECISIONS.md
index 36f0c3a..b335273 100644
--- a/mihomo/DECISIONS.md
+++ b/mihomo/DECISIONS.md
@@ -388,3 +388,21 @@ ships a release containing the fix, then pin that release instead.

 **Consequences:** BrowserLeaks DNS region matches the active exit on every preset (Cloudflare Los Angeles US on `proton`, Cloudflare FR on `warp`, per-exit aligned on `full`/`split`), ARC warm hits stay `0 ms`, and US CDN edges align with Proton LA egress. Trade-off: cold lookups in `PRESET=proton` add one FR-to-US WireGuard RTT (`~130–160 ms`). Apply live with `sudo PRESET=proton bash mihomo/install-service.sh` and `sudo PRESET=proton bash mihomo/probe-mihomo.sh`. Rollback: revert commit and re-run `install-service.sh`.

+## ADR-022 (2026-12-25): Route VPS tailscaled exit-node DNS through Mihomo local listener 198.19.0.1:53
+
+**Status:** Accepted (Manager-approved Option O1; complements ADR-021 across all four presets).
+
+**Context:** Even after deploying `PRESET=proton` with `ADR-021` tunnel-aligned DNS, BrowserLeaks continued showing Google Brussels (`2a00:1450:400c:c28::123`) and Cloudflare Paris (`2400:cb00:987:1024::ac40:b33e` / `::ac40:b30c`) alongside the FR VPS IP (`194.76.154.148` / `194.76.154.122`). Root-cause verification proved:
+- Mihomo's own DNS (`@1.1.1.1` / `/dns/query`) resolved cleanly via Proton US (`146.70.230.181`, `2400:cb00:1407:1024::6816:c2be`).
+- Both official Tailscale app clients and Mihomo `type: tailscale` clients (`adapter/outbound/tailscale.go` `DialContext` / `ResolveUDP` -> `lc.QueryDNS`) send exit-node DNS queries to VPS `tailscaled` (`100.100.100.100`).
+- VPS `tailscaled` read `/etc/resolv.pre-tailscale-backup.conf` (`1.1.1.1`, `8.8.8.8`), upgraded both to DoH TCP/443 (`net/dns/publicdns/publicdns.go`), and dialed them with `fwmark 0x80000/0xff0000` (matching `ip rule 5210: lookup main`), bypassing `mihomo0` and leaking directly out `ens3` (`194.76.154.73:34410 -> 8.8.8.8:443`, `194.76.154.73:54328 -> 1.1.1.1:443`).
+
+**Decision (Option O1):**
+- Bind Mihomo's local DNS listener to `listen: 198.19.0.1:53` on `lo` across all four presets and `mihomo/config.example.yaml`. `198.19.0.1` is non-loopback, absent from `publicdns.go`, routed via kernel table `local` (priority `0`, ahead of Tailscale rule `5210`), and never exposed on public `ens3`.
+- Add direct control-plane policies `'+.tailscale.com': [1.1.1.1, 1.0.0.1]` and `'+.tailscale.io': [1.1.1.1, 1.0.0.1]` so Tailscale control-plane bootstrap cannot deadlock if an upstream tunnel drops.
+- Ship `mihomo/tailscale-dns-hook.sh` (installed to `/usr/local/libexec/mihomo-tailscale-dns.sh` by `mihomo/install-service.sh`) and wire `After=network-online.target tailscaled.service` plus `ExecStartPre=+`/`ExecStartPost=+`/`ExecStopPost=+` (`prepare`/`enable`/`disable`) in `mihomo/mihomo.service`. The hook adds `198.19.0.1/32` to `lo`, saves `/etc/resolv.pre-tailscale-backup.conf` once to `/etc/mihomo/resolv.pre-tailscale.orig`, points `/etc/resolv.pre-tailscale-backup.conf` exclusively to `198.19.0.1`, bounces `tailscale set --accept-dns=false/true` without restarting `tailscaled` or dropping WireGuard sessions, and restores the original resolver on stop.
+- Extend `mihomo/probe-mihomo.sh` to enforce `listen: 198.19.0.1:53` and direct `+.tailscale.com`/`.io` in `_dns_tunnel_check`, reject wildcard `:53` listeners, verify `@198.19.0.1` and `@100.100.100.100` dual-stack `A`/`AAAA` answers, and reject physical VPS `/24` subnet or Google Brussels leaks in `_tailscale_dns_leak_check`.
+- Leave `ts-relay/` untouched (fixes both official Tailscale clients and Mihomo `tsnet` clients with zero phone reload).
+
+**Consequences:** Every exit-node DNS query from both official Tailscale clients and Mihomo `type: tailscale` clients now transits Mihomo's active preset tunnel with zero `194.76.154.0/24` or Google Brussels leak. Rollback: `sudo systemctl stop mihomo` automatically restores `/etc/mihomo/resolv.pre-tailscale.orig` and removes `198.19.0.1/32` from `lo`; reverting the commit and running `sudo PRESET=proton bash mihomo/install-service.sh` rolls back completely.
+
diff --git a/mihomo/README.md b/mihomo/README.md
index 340ace7..dc52ae6 100644
--- a/mihomo/README.md
+++ b/mihomo/README.md
@@ -7,7 +7,7 @@
 Domain/SNI-based routing as the only routing brain. Kernel IP routing cannot
 express "AI services behind Cloudflare → Proton" without swallowing whole
 CDN ranges. Mihomo TUN intercepts host traffic, matches domains (redir-host
-real-IP DNS over tunnel-aligned UDP 1.1.1.1/1.0.0.1 (ADR-021) + TLS/QUIC/HTTP sniffing), and exits through:
+real-IP DNS over tunnel-aligned UDP 1.1.1.1/1.0.0.1 (ADR-021) + local listener `198.19.0.1:53` for VPS `tailscaled` exit-node DNS (ADR-022) + TLS/QUIC/HTTP sniffing), and exits through:

 - `via-proton` — native userspace WireGuard to Proton (US), keys from
   `/etc/wireguard/proton.conf` at render time.
@@ -85,7 +85,8 @@ the complete flag set is mandatory (see DECISIONS ADR-002 and ADR-011):
 | `render-mihomo-config.sh` | Generates `/etc/mihomo/config.yaml` from `PROTON_CONF` and `USQUE_CONF` (dummy fallback is preview-only; real render refuses dummy keys); auto-detects ens3 subnet + Docker bridges + `cloudflared` UID; `DRY_RUN=1` prints masked config; surfaces `mihomo -t` failure output |
 | `cloudflared-user.conf` | systemd drop-in: runs cloudflared as user `cloudflared` (UID excluded from TUN, ADR-008) |
 | `config.example.yaml` | Generated shape (static example, dummy keys only) |
-| `install-service.sh` | Root install: Mihomo pinned binary (checksum), render, `-t` validate, unit install, retires legacy `usque-warp-socks.service`, **restarts if already running** |
+| `install-service.sh` | Root install: Mihomo pinned binary (checksum), render, `-t` validate, installs `tailscale-dns-hook.sh` to `/usr/local/libexec/mihomo-tailscale-dns.sh` (ADR-022), unit install, retires legacy `usque-warp-socks.service`, **restarts if already running** |
+| `tailscale-dns-hook.sh` | Systemd lifecycle hook (`prepare`/`enable`/`disable`, ADR-022): binds `198.19.0.1/32` on `lo`, backs up original `/etc/resolv.pre-tailscale-backup.conf` to `/etc/mihomo/resolv.pre-tailscale.orig`, points VPS `tailscaled` exclusively to `198.19.0.1`, restores on stop |
 | `ipv6-forwarding.conf` | sysctl.d sidecar: `net.ipv6.conf.all.forwarding=1` for Tailscale exit-node IPv6 transit (ADR-015) |
 | `mihomo.service` | systemd unit template (installs to `/etc/systemd/system/mihomo.service`) |
 | `probe-mihomo.sh` | Post-enable verification matrix (TUN, Proton, native MASQUE, UDP, `cloudflared`, `ts-sni-relay`) |
diff --git a/mihomo/config.example.yaml b/mihomo/config.example.yaml
index 70232f7..020c919 100644
--- a/mihomo/config.example.yaml
+++ b/mihomo/config.example.yaml
@@ -45,6 +45,7 @@ sniffer:

 dns:
   enable: true
+  listen: 198.19.0.1:53
   ipv6: true
   ipv6-timeout: 300
   cache-algorithm: arc
@@ -52,6 +53,8 @@ dns:
   default-nameserver: [1.1.1.1, 1.0.0.1]
   nameserver-policy:
     '+.ts.net': '100.100.100.100'
+    '+.tailscale.com': [1.1.1.1, 1.0.0.1]
+    '+.tailscale.io': [1.1.1.1, 1.0.0.1]
     'rule-set:openai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     'rule-set:anthropic': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     'rule-set:google': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
diff --git a/mihomo/install-service.sh b/mihomo/install-service.sh
index 361995f..1a6614a 100755
--- a/mihomo/install-service.sh
+++ b/mihomo/install-service.sh
@@ -108,6 +108,12 @@ install -m 0644 "$SCRIPT_DIR/ipv6-forwarding.conf" /etc/sysctl.d/90-mihomo-ipv6-
 sysctl -q -p /etc/sysctl.d/90-mihomo-ipv6-forwarding.conf
 echo "IPv6 forwarding: net.ipv6.conf.all.forwarding=$(sysctl -n net.ipv6.conf.all.forwarding)"

+# Install ADR-022 Tailscale exit-node DNS lifecycle hook (validate-only safe:
+# the hook runs only when mihomo.service starts, restarts, or stops).
+install -d -m 0755 /usr/local/libexec
+install -m 0755 "$SCRIPT_DIR/tailscale-dns-hook.sh" /usr/local/libexec/mihomo-tailscale-dns.sh
+echo "Hook installed: /usr/local/libexec/mihomo-tailscale-dns.sh"
+
 install -m 0644 "$SCRIPT_DIR/mihomo.service" /etc/systemd/system/mihomo.service
 systemctl daemon-reload
 echo "Unit installed: /etc/systemd/system/mihomo.service"
diff --git a/mihomo/mihomo.service b/mihomo/mihomo.service
index bcf2e7e..65618d8 100644
--- a/mihomo/mihomo.service
+++ b/mihomo/mihomo.service
@@ -1,6 +1,6 @@
 [Unit]
 Description=Mihomo TUN domain routing (full-switch)
-After=network-online.target
+After=network-online.target tailscaled.service
 Wants=network-online.target

 [Service]
@@ -8,7 +8,10 @@ Type=simple
 Environment=SKIP_SYSTEM_IPV6_CHECK=1
 WorkingDirectory=/etc/mihomo
 ExecStartPre=/usr/local/bin/mihomo -t -d /etc/mihomo -f /etc/mihomo/config.yaml
+ExecStartPre=+/usr/local/libexec/mihomo-tailscale-dns.sh prepare
 ExecStart=/usr/local/bin/mihomo -d /etc/mihomo -f /etc/mihomo/config.yaml
+ExecStartPost=+/usr/local/libexec/mihomo-tailscale-dns.sh enable
+ExecStopPost=+/usr/local/libexec/mihomo-tailscale-dns.sh disable
 Restart=on-failure
 RestartSec=5s
 AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
diff --git a/mihomo/probe-mihomo.sh b/mihomo/probe-mihomo.sh
index 4d1b952..4a792f2 100755
--- a/mihomo/probe-mihomo.sh
+++ b/mihomo/probe-mihomo.sh
@@ -142,7 +142,7 @@ case "$PRESET" in
     ;;
 esac

-echo "== Real-IP DNS (redir-host, no fake-ip, ADR-011/020/021) =="
+echo "== Real-IP DNS (redir-host, no fake-ip, ADR-011/020/021/022) =="
 # Verify Mihomo returns real public IPv4/IPv6 answers (never fake-ip, CGNAT,
 # private, or ULA ranges that trigger SSRF guards in tools such as blowsh)
 # and report measured dig query latency in milliseconds (warn only if >500ms).
@@ -246,10 +246,15 @@ if "8.8.8.8" in dns_joined:
     raise SystemExit(1)

 want_default = "via-proton" if preset == "proton" else "via-warp"
+listen_val = ""
 ns_entries = []
 policy_lines = []
 sub = ""
 for ln in dns_lines:
+    m_listen = re.match(r"^  listen:\s*['\"]?([^'\"]+)['\"]?$", ln)
+    if m_listen:
+        listen_val = m_listen.group(1).strip()
+        continue
     m_sub = re.match(r"^  ([A-Za-z0-9_-]+):", ln)
     if m_sub:
         sub = m_sub.group(1)
@@ -261,23 +266,38 @@ for ln in dns_lines:
     elif sub == "nameserver-policy":
         policy_lines.append(ln.strip())

+if listen_val != "198.19.0.1:53":
+    print(f"listen={listen_val!r}, expected '198.19.0.1:53'")
+    raise SystemExit(1)
+
 want_ns = [f"1.1.1.1#{want_default}", f"1.0.0.1#{want_default}"]
 if ns_entries != want_ns:
     print(f"nameserver={ns_entries!r}, expected {want_ns!r}")
     raise SystemExit(1)

+for ctrl in ("+.tailscale.com", "+.tailscale.io"):
+    if not any(
+        ctrl in pl
+        and "1.1.1.1" in pl
+        and "1.0.0.1" in pl
+        and "#via-" not in pl
+        for pl in policy_lines
+    ):
+        print(f"missing direct nameserver-policy for {ctrl}")
+        raise SystemExit(1)
+
 policy_text = "\n".join(policy_lines)
 if preset in ("full", "split"):
     for rs in ("rule-set:openai", "rule-set:anthropic", "rule-set:google", "rule-set:spotify"):
         if not any(rs in pl and "1.1.1.1#via-proton" in pl and "1.0.0.1#via-proton" in pl for pl in policy_lines):
             print(f"missing #via-proton nameserver-policy for {rs}")
             raise SystemExit(1)
-    print(f"default=#{want_default}, split=#via-proton, no 8.8.8.8")
+    print(f"default=#{want_default}, split=#via-proton, listen=198.19.0.1:53, no 8.8.8.8")
 else:
     if "rule-set:" in policy_text:
         print(f"unexpected rule-set policy in PRESET={preset}")
         raise SystemExit(1)
-    print(f"default=#{want_default}, no 8.8.8.8")
+    print(f"default=#{want_default}, listen=198.19.0.1:53, no 8.8.8.8")
 PY
   )"; then
     pass "DNS tunnel alignment matches PRESET=$preset ($msg)"
@@ -288,6 +308,92 @@ PY
 _dns_cfg_raw="$(cat /etc/mihomo/config.yaml 2>/dev/null || sudo -n cat /etc/mihomo/config.yaml 2>/dev/null || true)"
 _dns_tunnel_check "$PRESET" "$_dns_cfg_raw"

+echo "== Tailscale Exit-Node DNS Anti-Leak (ADR-022) =="
+# Verify Mihomo's local DNS listener is bound strictly to 198.19.0.1:53 (never
+# wildcard 0.0.0.0:53 or [::]:53 on public ens3), answers IPv4+IPv6, and routes
+# Tailscale MagicDNS (100.100.100.100) through the active tunnel without leaking
+# the physical VPS /24 subnet or Google Brussels resolvers.
+_ss_udp53="$(ss -uln 2>/dev/null || true)"
+if printf '%s\n' "$_ss_udp53" | grep -Eq '[[:space:]]198\.19\.0\.1:53([[:space:]]|$)'; then
+  pass "Mihomo local DNS listener bound on 198.19.0.1:53"
+else
+  fail "Mihomo local DNS listener 198.19.0.1:53 not bound"
+fi
+if printf '%s\n' "$_ss_udp53" | grep -Eq '[[:space:]](0\.0\.0\.0|\*|\[::\]):53([[:space:]]|$)'; then
+  fail "wildcard port 53 listener detected (public open-resolver risk)"
+else
+  pass "no wildcard port 53 listener on public interfaces"
+fi
+
+_dns_local4="$(dig +noall +answer +stats +time=5 @198.19.0.1 ipleak.net A 2>/dev/null || true)"
+_dns_check "ipleak.net@198.19.0.1" "A" "$_dns_local4"
+_dns_local6="$(dig +noall +answer +stats +time=5 @198.19.0.1 ipleak.net AAAA 2>/dev/null || true)"
+_dns_check "ipleak.net@198.19.0.1" "AAAA" "$_dns_local6"
+
+_tailscale_dns_leak_check() {
+  # Validate whoami.ds.akahelp.net TXT returned via Tailscale 100.100.100.100:
+  # reject empty replies, physical VPS /24 subnet leaks (e.g. 194.76.154.), and
+  # Google Brussels resolvers (2a00:1450:400c:).
+  local phys_prefix="$1" raw_txt="$2"
+  local msg
+  if msg="$(PHYS_PREFIX="$phys_prefix" RAW_TXT="$raw_txt" python3 - <<'PY'
+import os, re, sys
+
+phys = os.environ.get("PHYS_PREFIX", "").strip()
+txt = os.environ.get("RAW_TXT", "").strip()
+if not txt:
+    print("empty whoami.ds.akahelp.net response via 100.100.100.100")
+    raise SystemExit(1)
+if phys and phys in txt:
+    print(f"leaked physical VPS subnet {phys}* in exit-node DNS ({txt})")
+    raise SystemExit(1)
+if "2a00:1450:400c:" in txt:
+    print(f"leaked Google Brussels resolver 2a00:1450:400c: ({txt})")
+    raise SystemExit(1)
+ips = re.findall(r'"ip"\s+"([^"]+)"', txt)
+nss = re.findall(r'"ns"\s+"([^"]+)"', txt)
+if not ips and not nss:
+    print(f"missing ip/ns fields in TXT ({txt})")
+    raise SystemExit(1)
+summary = ", ".join(filter(None, [f"ip={ips[0]}" if ips else "", f"ns={nss[0]}" if nss else ""]))
+print(summary)
+PY
+  )"; then
+    pass "Tailscale exit-node DNS (@100.100.100.100) tunnel-aligned ($msg)"
+  else
+    fail "Tailscale exit-node DNS leak detected (${msg:-unknown})"
+  fi
+}
+
+if systemctl is-active --quiet tailscaled.service 2>/dev/null; then
+  if [ -f /etc/resolv.conf ] && grep -q 'generated by tailscale' /etc/resolv.conf; then
+    _ts_bk_ns="$(awk '/^[[:space:]]*nameserver[[:space:]]+/ {print $2}' /etc/resolv.pre-tailscale-backup.conf 2>/dev/null || true)"
+    if [ "$_ts_bk_ns" = "198.19.0.1" ]; then
+      pass "/etc/resolv.pre-tailscale-backup.conf pinned exclusively to 198.19.0.1"
+    else
+      fail "/etc/resolv.pre-tailscale-backup.conf nameservers='$_ts_bk_ns', expected only '198.19.0.1'"
+    fi
+  fi
+  _ts_dns4="$(dig +noall +answer +stats +time=5 @100.100.100.100 ipleak.net A 2>/dev/null || true)"
+  _dns_check "ipleak.net@100.100.100.100" "A" "$_ts_dns4"
+  _ts_dns6="$(dig +noall +answer +stats +time=5 @100.100.100.100 ipleak.net AAAA 2>/dev/null || true)"
+  _dns_check "ipleak.net@100.100.100.100" "AAAA" "$_ts_dns6"
+
+  _phys_dev="$(ip -4 route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')"
+  _phys_ip=""
+  if [ -n "$_phys_dev" ]; then
+    _phys_ip="$(ip -4 -o addr show dev "$_phys_dev" 2>/dev/null | awk '{print $4; exit}' | cut -d/ -f1)"
+  fi
+  _phys_prefix=""
+  if [ -n "$_phys_ip" ]; then
+    _phys_prefix="$(printf '%s' "$_phys_ip" | awk -F. 'NF==4 {printf "%s.%s.%s.", $1, $2, $3}')"
+  fi
+  _ts_whoami="$(dig +time=5 +short @100.100.100.100 whoami.ds.akahelp.net TXT 2>/dev/null || true)"
+  _tailscale_dns_leak_check "$_phys_prefix" "$_ts_whoami"
+else
+  warn "tailscaled.service inactive; skipping @100.100.100.100 exit-node DNS leak checks"
+fi
+
 echo "== Egress: default path (preset=$PRESET) =="
 TRACE="$(curl -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
 # Default MATCH target differs by preset: proton requires US Proton egress,
diff --git a/mihomo/render-mihomo-config.sh b/mihomo/render-mihomo-config.sh
index 5bea1ce..757bd3b 100755
--- a/mihomo/render-mihomo-config.sh
+++ b/mihomo/render-mihomo-config.sh
@@ -388,15 +388,20 @@ sniffer:
   enable: false
 SNIFFER_OFF_EOF
   fi
-  # ADR-021 (updating ADR-020): tunnel server DNS through each preset's active
-  # exit so DNS geolocation matches data egress across all four presets while
-  # preserving redir-host, ARC cache, and full dual-stack IPv4+IPv6 support.
-  # Bootstrap/provider DNS stays direct [1.1.1.1, 1.0.0.1] (zero 8.8.8.8) so
-  # tunnel startup and DIRECT provider fetches never deadlock.
+  # ADR-021/022: tunnel server DNS through each preset's active exit so DNS
+  # geolocation matches data egress across all four presets while preserving
+  # redir-host, ARC cache, and full dual-stack IPv4+IPv6 support.
+  # Local listener 198.19.0.1:53 on lo (prepared by tailscale-dns-hook.sh)
+  # lets VPS tailscaled forward exit-node DNS into Mihomo via kernel table
+  # local (priority 0, ahead of Tailscale rule 5210 fwmark 0x80000) without
+  # exposing port 53 on public ens3 or triggering publicdns.go DoH upgrades.
+  # Bootstrap, provider, and Tailscale control-plane DNS stay direct
+  # [1.1.1.1, 1.0.0.1] (zero 8.8.8.8) so tunnel startup never deadlocks.
   cat <<YAML_EOF

 dns:
   enable: true
+  listen: 198.19.0.1:53
   ipv6: true
   ipv6-timeout: 300
   cache-algorithm: arc
@@ -404,6 +409,8 @@ dns:
   default-nameserver: [1.1.1.1, 1.0.0.1]
   nameserver-policy:
     '+.ts.net': '100.100.100.100'
+    '+.tailscale.com': [1.1.1.1, 1.0.0.1]
+    '+.tailscale.io': [1.1.1.1, 1.0.0.1]
 YAML_EOF
   # In full and split presets, resolve Proton-routed AI, Google, and Spotify
   # domains via #via-proton so their DNS matches their US Proton exit (ADR-021).
diff --git a/mihomo/tailscale-dns-hook.sh b/mihomo/tailscale-dns-hook.sh
new file mode 100755
index 0000000..dd7fa9f
--- /dev/null
+++ b/mihomo/tailscale-dns-hook.sh
@@ -0,0 +1,213 @@
+#!/usr/bin/env bash
+# Sibling Docs: mihomo/README.md | Decisions: mihomo/DECISIONS.md
+# Systemd lifecycle hook for ADR-022: routes VPS tailscaled exit-node DNS
+# through Mihomo's dedicated local listener (198.19.0.1:53 on lo) so exit-node
+# client DNS (both official Tailscale app and Mihomo tsnet clients) resolves
+# through the active Mihomo preset tunnel instead of bypassing via rule 5210
+# (fwmark 0x80000 -> ens3 DoH TCP/443). Restores original upstream DNS on stop.
+set -euo pipefail
+
+# Configurable paths and binaries (defaults target production VPS; overridable
+# in non-root unit tests without mutating host state).
+DNS_IP="${DNS_IP:-198.19.0.1}"
+DNS_PORT="${DNS_PORT:-53}"
+DNS_DEV="${DNS_DEV:-lo}"
+RESOLV_CONF="${RESOLV_CONF:-/etc/resolv.conf}"
+RESOLV_BACKUP="${RESOLV_BACKUP:-/etc/resolv.pre-tailscale-backup.conf}"
+ORIG_BACKUP="${ORIG_BACKUP:-/etc/mihomo/resolv.pre-tailscale.orig}"
+POLL_ATTEMPTS="${POLL_ATTEMPTS:-25}"
+POLL_INTERVAL="${POLL_INTERVAL:-0.2}"
+IP_BIN="${IP_BIN:-ip}"
+SS_BIN="${SS_BIN:-ss}"
+SYSTEMCTL_BIN="${SYSTEMCTL_BIN:-systemctl}"
+TAILSCALE_BIN="${TAILSCALE_BIN:-tailscale}"
+MANAGED_MARKER="# Managed by mihomo (ADR-022)"
+
+# Reject wildcard or empty listen IPs so this hook can never configure a public
+# open DNS resolver on ens3.
+validate_dns_ip() {
+  case "$DNS_IP" in
+    ""|"0.0.0.0"|"::"|"[::]")
+      echo "ERROR: DNS_IP must be a non-wildcard local IPv4 address (got '$DNS_IP')" >&2
+      exit 1
+      ;;
+  esac
+}
+
+# Atomically write content to a destination path with mode 0644 so readers never
+# observe a half-written resolv.conf or backup file.
+write_atomic() {
+  local dest="$1" content="$2"
+  local dest_dir tmp_file
+  dest_dir="$(dirname "$dest")"
+  mkdir -p "$dest_dir"
+  tmp_file="$(mktemp "${dest_dir}/.mihomo-ts-dns.XXXXXX")"
+  printf '%s\n' "$content" > "$tmp_file"
+  chmod 0644 "$tmp_file"
+  mv -f "$tmp_file" "$dest"
+}
+
+# Return 0 only when the tailscale CLI is installed and tailscaled.service is active.
+is_tailscale_active() {
+  command -v "$TAILSCALE_BIN" >/dev/null && "$SYSTEMCTL_BIN" is-active --quiet tailscaled.service
+}
+
+# Check whether Mihomo has bound the expected local UDP DNS socket (DNS_IP:DNS_PORT).
+is_listener_ready() {
+  local escaped_ip
+  escaped_ip="${DNS_IP//./\\.}"
+  "$SS_BIN" -uln | grep -Eq "[[:space:]]${escaped_ip}:${DNS_PORT}([[:space:]]|$)"
+}
+
+# Check whether a file already references our managed marker or managed DNS_IP.
+file_has_managed_dns() {
+  local path="$1"
+  local escaped_ip
+  escaped_ip="${DNS_IP//./\\.}"
+  [ -f "$path" ] || return 1
+  if grep -qF "$MANAGED_MARKER" "$path"; then
+    return 0
+  fi
+  grep -Eq "^[[:space:]]*nameserver[[:space:]]+${escaped_ip}([[:space:]]|$)" "$path"
+}
+
+# Return the original pre-mihomo upstream resolver text, falling back safely to
+# 1.1.1.1 if no saved original backup exists.
+read_restore_content() {
+  if [ -f "$ORIG_BACKUP" ] && [ -s "$ORIG_BACKUP" ]; then
+    cat "$ORIG_BACKUP"
+  else
+    printf 'nameserver 1.1.1.1\n'
+  fi
+}
+
+# ExecStartPre=+: add 198.19.0.1/32 to lo BEFORE mihomo starts so dns.listen
+# binds deterministically without racing TUN creation or exposing port 53 on ens3.
+cmd_prepare() {
+  validate_dns_ip
+  "$IP_BIN" addr replace "${DNS_IP}/32" dev "$DNS_DEV"
+  echo "Prepared local DNS address ${DNS_IP}/32 on ${DNS_DEV}"
+}
+
+# ExecStartPost=+: wait for Mihomo to bind 198.19.0.1:53, back up the original
+# pre-tailscale resolver once, point tailscaled's backup file solely to
+# 198.19.0.1, and bounce --accept-dns to reload tailscaled's forwarder without
+# dropping WireGuard sessions.
+cmd_enable() {
+  validate_dns_ip
+
+  # Poll until Mihomo opens 198.19.0.1:53; never switch tailscaled to an unbound port.
+  local attempt=0 ready=0
+  while [ "$attempt" -lt "$POLL_ATTEMPTS" ]; do
+    if is_listener_ready; then
+      ready=1
+      break
+    fi
+    attempt=$((attempt + 1))
+    sleep "$POLL_INTERVAL"
+  done
+  if [ "$ready" -ne 1 ]; then
+    echo "WARN: ${DNS_IP}:${DNS_PORT} not listening after ${POLL_ATTEMPTS} checks; leaving tailscaled DNS unchanged" >&2
+    return 0
+  fi
+
+  if ! is_tailscale_active; then
+    echo "tailscaled inactive or absent; skipping Tailscale exit-node DNS hook"
+    return 0
+  fi
+
+  if [ ! -f "$RESOLV_CONF" ]; then
+    echo "WARN: $RESOLV_CONF missing; leaving tailscaled DNS unchanged" >&2
+    return 0
+  fi
+
+  # Handle recovery if a prior interrupted bounce left our managed file directly
+  # in /etc/resolv.conf with --accept-dns=false.
+  if grep -qF "$MANAGED_MARKER" "$RESOLV_CONF" && ! grep -q 'generated by tailscale' "$RESOLV_CONF"; then
+    if ! "$TAILSCALE_BIN" set --accept-dns=true; then
+      echo "WARN: tailscale set --accept-dns=true failed during recovery; keeping $RESOLV_CONF" >&2
+    fi
+    return 0
+  fi
+
+  # Do not clobber an operator's custom non-Tailscale /etc/resolv.conf.
+  if ! grep -q 'generated by tailscale' "$RESOLV_CONF"; then
+    echo "WARN: $RESOLV_CONF is not Tailscale-managed; leaving custom DNS unchanged" >&2
+    return 0
+  fi
+
+  # Capture the original upstream resolver exactly once; never overwrite it with 198.19.0.1.
+  if [ ! -f "$ORIG_BACKUP" ]; then
+    if [ -f "$RESOLV_BACKUP" ] && [ -s "$RESOLV_BACKUP" ] && ! file_has_managed_dns "$RESOLV_BACKUP"; then
+      write_atomic "$ORIG_BACKUP" "$(cat "$RESOLV_BACKUP")"
+    else
+      write_atomic "$ORIG_BACKUP" "nameserver 1.1.1.1"
+    fi
+  fi
+
+  # Write a single nameserver entry (never mix with 1.1.1.1 or 8.8.8.8, which
+  # would re-introduce direct ens3 leaks).
+  local managed_body
+  managed_body="$(printf '%s — restored automatically when mihomo.service stops\nnameserver %s' "$MANAGED_MARKER" "$DNS_IP")"
+  write_atomic "$RESOLV_BACKUP" "$managed_body"
+
+  # Bounce --accept-dns so tailscaled reloads GetBaseConfig() from RESOLV_BACKUP
+  # without restarting tailscaled or dropping active WireGuard/SSH sessions.
+  if ! "$TAILSCALE_BIN" set --accept-dns=false; then
+    echo "WARN: tailscale set --accept-dns=false failed; restoring $RESOLV_BACKUP" >&2
+    write_atomic "$RESOLV_BACKUP" "$(read_restore_content)"
+    return 0
+  fi
+  if ! "$TAILSCALE_BIN" set --accept-dns=true; then
+    echo "WARN: tailscale set --accept-dns=true failed; $RESOLV_CONF retains $DNS_IP" >&2
+    return 0
+  fi
+
+  echo "Routed tailscaled upstream DNS to ${DNS_IP}:${DNS_PORT}"
+}
+
+# ExecStopPost=+: atomically restore original upstream DNS whenever mihomo stops
+# or fails startup, then remove 198.19.0.1/32 from lo so host DNS self-heals.
+cmd_disable() {
+  validate_dns_ip
+
+  local restore_body
+  restore_body="$(read_restore_content)"
+
+  if [ -f "$RESOLV_CONF" ] && grep -q 'generated by tailscale' "$RESOLV_CONF"; then
+    if file_has_managed_dns "$RESOLV_BACKUP"; then
+      write_atomic "$RESOLV_BACKUP" "$restore_body"
+      if is_tailscale_active; then
+        if ! "$TAILSCALE_BIN" set --accept-dns=false || ! "$TAILSCALE_BIN" set --accept-dns=true; then
+          echo "WARN: tailscale DNS reload during disable returned non-zero" >&2
+        fi
+      fi
+    fi
+  elif file_has_managed_dns "$RESOLV_CONF"; then
+    # Interrupted mid-bounce state: restore directly to /etc/resolv.conf and
+    # hand DNS management back to Tailscale if active.
+    write_atomic "$RESOLV_CONF" "$restore_body"
+    if is_tailscale_active; then
+      if ! "$TAILSCALE_BIN" set --accept-dns=true; then
+        echo "WARN: tailscale set --accept-dns=true during disable returned non-zero" >&2
+      fi
+    fi
+  fi
+
+  # Remove local DNS IP only if currently assigned (safe if ExecStartPre failed early).
+  if "$IP_BIN" -4 addr show dev "$DNS_DEV" | grep -qF "${DNS_IP}/32"; then
+    "$IP_BIN" addr del "${DNS_IP}/32" dev "$DNS_DEV"
+  fi
+
+  echo "Restored tailscaled upstream DNS and cleaned ${DNS_IP}/32 on ${DNS_DEV}"
+}
+
+case "${1:-}" in
+  prepare) cmd_prepare ;;
+  enable)  cmd_enable ;;
+  disable) cmd_disable ;;
+  *)
+    echo "Usage: $0 {prepare|enable|disable}" >&2
+    exit 2
+    ;;
+esac
```
<!-- END_GIT_DIFF -->
