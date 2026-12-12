# Task 06: System Audit, Native Mihomo WARP L3/L4 Feasibility, and ts-relay Hardening

**File:** `tasks/qa/06-system-audit-warp-l3-and-ts-relay-hardening.md`
**Source:** orchestrator
**Type:** improvement
**Status:** in-progress
**Submitted:** 2026-12-12T13:18:47Z
**Started:** 2026-12-12T13:04:48Z

## Goal

1. Empirically test whether native Mihomo (`type: masque` or `type: wireguard` + `amnezia-wg-option`) can carry Cloudflare WARP IPv4, IPv6, and UDP L3/L4 traffic directly on this host (`Phase 1` decision gate).
2. If Phase 1 passes (Branch A or B), cut `via-warp` over to native Mihomo and retire `usque-warp-socks.service` (`Phase 2`). If both fail (Branch C), halt before Phase 2 and surface `context-reports/task-06-warp-l3-empirical.md` for Manager decision on the route-less `usque nativetun` fallback.
3. Harden `ts-relay/` (`ts-sni-relay.py` dual-stack unprivileged daemon, `ts-sni-relay.service`, `install.sh`, `clients/mihomo-tailscale.yaml`) and delete legacy Xray Hysteria2 / `ts-relay-net.sh` / dead `proton/*` `.gitignore` rules (`Phase 3`).
4. Expand `mihomo/probe-mihomo.sh` to cover UDP end-to-end, `cloudflared`, and `ts-sni-relay`, and synchronize all slice and root docs (`Phase 4`).

## Blueprint Reference

- **Decision ref:** `option_ref: O1` (tradeoffs `T1–T4`)
- **Q1 (Routing split):** Google + Spotify + AI via Proton US (IPv4 + IPv6); all other traffic via native Mihomo WARP (IPv4 + IPv6).
- **Q2 (Cleanup):** Delete legacy Xray Hysteria2 files (`ts-relay/server/config.json`, `ts-relay/server/xray.service`, `ts-relay/clients/mihomo-client.yaml`, `ts-relay/ts-relay-net.sh`) and dead `proton/*` `.gitignore` rules.

## Phase 1: Empirical Native-Mihomo WARP L3/L4 Feasibility Gate (Non-Destructive, `/tmp` Only)

- Test 1A: Query latest `MetaCubeX/mihomo` release and test `/usr/local/bin/mihomo -t` on a dummy `type: masque` snippet inside `mktemp -d`. If supported, verify IPv4, IPv6, and UDP DNS over `1.1.1.1:53` in an isolated `/tmp` instance.
- Test 1B: If Test 1A is unavailable/fails, register a throwaway `wgcf` (`v2.3.1`, sha256 `4fb7a136aa470ece11d17949c7db07b040ec9c604742dc8680bcf1889f85d0c8`) profile inside `mktemp -d` and test authenticated `type: wireguard` (plain and `amnezia-wg-option`) across candidate WARP endpoints/ports for IPv4, IPv6, and UDP.
- Decision Gate: Branch A (`type: masque` passes) or Branch B (`type: wireguard` passes) -> Phase 2; Branch C (both fail) -> HALT before Phase 2 and report `context-reports/task-06-warp-l3-empirical.md`.

## Phase 2: Single-Process Mihomo WARP Cutover

- Update `mihomo/render-mihomo-config.sh`, `mihomo/config.example.yaml`, `mihomo/mihomo.service`, and `mihomo/install-service.sh` for native `via-warp`, remove `usque-warp-socks.service`, and verify live IPv4 + IPv6 + UDP egress before retiring host `usque` artifacts.

## Phase 3: `ts-relay/` Hardening, Client Config Audit & Legacy Xray Deletion

- Delete `ts-relay/server/config.json`, `ts-relay/server/xray.service`, `ts-relay/clients/mihomo-client.yaml`, `ts-relay/ts-relay-net.sh`, and dead `proton/*` lines in `.gitignore`.
- Harden `ts-relay/ts-sni-relay.py` (dual-stack, RFC hostname validation, connection cap, timeouts, live DNS permitting Mihomo fake-IP ranges).
- Modernize `ts-relay/ts-sni-relay.service` (unprivileged `ts-relay` user, `CAP_NET_BIND_SERVICE`) and `ts-relay/install.sh` (no fwmark/table 100), deploy live, and fix `ts-relay/clients/mihomo-tailscale.yaml`.

## Phase 4: Unified Verification Matrix & Reproducible Documentation

- Expand `mihomo/probe-mihomo.sh` with word-boundary `exclude-uid`, UDP end-to-end, `cloudflared` readiness, and `ts-sni-relay` checks.
- Update `mihomo/DECISIONS.md` (`ADR-010`), `mihomo/README.md`, `ts-relay/DECISIONS.md` (`ADR-003`), `ts-relay/README.md`, `ts-relay/SETUP.md`, `README.md`, `AGENTS.md`, `staging/checksums.txt`, and `CHANGELOG.md`.

## Local TODOs

- [x] Step 1: Create and claim Task 06 into `tasks/in-progress/` and lint
- [x] Step 2: Test 1A — Native Mihomo `type: masque` check
- [x] Step 3: Test 1B — Authenticated WARP `type: wireguard` + `amnezia-wg-option` check (skipped: Branch A passed in Test 1A)
- [x] Step 4: Phase 1 Decision Gate (Branch A / B / C) — **Branch A PASSED** (`type: masque` native in `v1.19.34`)
- [x] Step 5: Phase 2 — Native `via-warp` cutover and `usque-warp-socks` retirement
- [x] Step 6: Phase 3 — Delete unused legacy Xray/net/proton `.gitignore` entries
- [x] Step 7: Phase 3 — Harden `ts-relay/ts-sni-relay.py`
- [x] Step 8: Phase 3 — Modernize and deploy `ts-relay/ts-sni-relay.service` & `ts-relay/install.sh`
- [x] Step 9: Phase 3 — Audit and fix `ts-relay/clients/mihomo-tailscale.yaml`
- [x] Step 10: Phase 4 — Expand `mihomo/probe-mihomo.sh`
- [x] Step 11: Phase 4 — Synchronize all docs, ADRs, and `CHANGELOG.md`

## Acceptance Criteria

- [x] Phase 1 empirical gate executed non-destructively in `/tmp` with results recorded in `context-reports/task-06-warp-l3-empirical.md` and `## Execution Log & Reasoning`
- [x] Phase 2 completed (if Branch A/B) or cleanly halted before Phase 2 (if Branch C)
- [x] Legacy Xray Hysteria2 files, `ts-relay/ts-relay-net.sh`, and dead `proton/*` `.gitignore` lines removed
- [x] `ts-relay/ts-sni-relay.py`, `ts-relay/ts-sni-relay.service`, and `ts-relay/install.sh` hardened, deployed as `ts-relay`, and verified live on `:443`
- [x] `ts-relay/clients/mihomo-tailscale.yaml` fixed (`192.200.0.0/24`, `+.tailscale.com` DNS) and validated with `mihomo -t`
- [x] `mihomo/probe-mihomo.sh` expanded and passing (`exit 0`) with UDP, `cloudflared`, and `ts-sni-relay` assertions
- [x] All slice and root docs (`mihomo/`, `ts-relay/`, `README.md`, `AGENTS.md`, `CHANGELOG.md`) synchronized with zero stale references or leaked secrets

## Verification Evidence

- **Test command:** rtk test bash mihomo/probe-mihomo.sh
- **Expected result:** Exit code 0 (`== ALL-CHECKS-PASSED ==`) covering Proton US v4+v6, WARP v4+v6, UDP end-to-end, `cloudflared`, and `ts-sni-relay`
- **Actual result:** `== ALL-CHECKS-PASSED ==` (after fixing `ps -eo user:20=` truncation in `mihomo/probe-mihomo.sh`; initial run exited 1 on `cloudflared` username truncation `cloudfl+`)
- **Exit code:** 0
- **Additional verified runs:**
  - `rtk test bash -n mihomo/render-mihomo-config.sh mihomo/install-service.sh mihomo/probe-mihomo.sh ts-relay/install.sh` -> exit 0
  - `rtk test python3 -m py_compile ts-relay/ts-sni-relay.py` -> exit 0
  - `rtk test python3 -c '...validate_host/parse_sni/live :443 EOF...'` -> `TS_RELAY_ADVERSARIAL_OK`, exit 0
  - `rtk test bash -c 'OUT=$(DRY_RUN=1 bash mihomo/render-mihomo-config.sh); ! printf "%s" "$OUT" | grep -q "AAAAAAAAAAA="'` -> exit 0
  - `rtk test bash -c '.../usr/local/bin/mihomo -t -d "$T" -f ts-relay/clients/mihomo-tailscale.yaml'` -> `test is successful`, exit 0
  - `grep -rnE 'ts-relay-net\.sh|usque/ssh-link|mihomo-client\.yaml|xray\.service' ts-relay/ README.md AGENTS.md | grep -v 'DECISIONS.md'` -> zero stale references (only historical cleanup mentions in `ts-relay/README.md` and `ts-relay/install.sh`)
- **QA Hotfix verified runs (V1–V3):**
  - `rtk test bash -n mihomo/render-mihomo-config.sh` -> exit 0
  - `rtk test bash -n mihomo/install-service.sh` -> exit 0
  - `rtk test bash -n mihomo/probe-mihomo.sh` -> exit 0
  - `rtk test bash -n ts-relay/install.sh` -> exit 0
  - `rtk test python3 -m py_compile ts-relay/ts-sni-relay.py` -> exit 0
  - `sudo -n bash ts-relay/install.sh` -> `install OK (user=ts-relay)`, exit 0
  - `rtk test python3 -c '...slow-trickle ClientHello deadline on 127.0.0.1:443...'` -> `SLOWLORIS_DEADLINE_OK elapsed=11.0s`, exit 0
  - `rtk test bash mihomo/probe-mihomo.sh` -> `== ALL-CHECKS-PASSED ==` (including `real UDP/123 round-trip via via-warp (time.cloudflare.com)` and `real UDP/123 round-trip via via-proton (time.google.com)`), exit 0
- **Code Reviewer polish verified runs (N1–N3):**
  - `rtk test bash -n ts-relay/install.sh` -> exit 0
  - `grep -n 'UDP/123 SNTP' README.md CHANGELOG.md` -> 1 match each (`README.md:60`, `CHANGELOG.md:29`), exit 0
  - `grep -n 'user:20=' ts-relay/install.sh` -> 1 match (`ts-relay/install.sh:48`), exit 0

## Definition of Done

The task is NOT done unless ALL of the following are true:

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Cutting over `via-warp` or redeploying `ts-sni-relay` could break default egress or Tailscale control-plane relay on `:443`.
- **Rollback plan:** Phase 1 runs strictly in `mktemp -d` without touching `/etc/mihomo/config.yaml` or live units. If Phase 2 fails, revert `mihomo/` changes and restart `usque-warp-socks.service` + `mihomo.service`. If `ts-sni-relay` fails, restore previous `/usr/local/bin/ts-sni-relay.py` and restart `ts-sni-relay.service`.

---

## Execution Log & Reasoning

- **Phase 1 (Branch A PASSED):** Installed `mihomo v1.19.34` natively supports `type: masque` (`MetaCubeX/mihomo` `adapter/outbound/masque.go`). Stripping PEM headers from `endpoint_pub_key` and `private_key` in `/etc/usque/config.json` yields the raw base64 DER keys Mihomo expects. Isolated `/tmp` testing (`127.0.0.1:17890`) passed IPv4 (`warp=on`, `loc=FR`), IPv6 (`2a09:bac1:2780:48::40d:a`), and UDP DNS (`1.1.1.1:53`). Test 1B (`wgcf`) was skipped per Branch A.
- **Phase 2 (Single-Process Native WARP Cutover):** Updated `mihomo/render-mihomo-config.sh` to parse `/etc/usque/config.json` and emit `via-warp` as `type: masque` (`interface-name: ens3`, `ip-version: dual`, `mtu: 1280`, `udp: true`), keeping `exclude-uid` for `cloudflared` only. Updated `mihomo/config.example.yaml`, `mihomo/mihomo.service`, and `mihomo/install-service.sh` (removed PR #107 Go build chain and retired `usque-warp-socks.service` + `/usr/local/bin/usque` after `mihomo -t` passed). Deleted `mihomo/usque-warp-socks.service`. Live cutover verified IPv4+IPv6 WARP, IPv4+IPv6 Proton US, UDP DNS, and zero `mihomo` journal warnings/errors.
- **Phase 3 (`ts-relay/` Hardening & Cleanup):** Deleted `ts-relay/server/config.json`, `ts-relay/server/xray.service`, `ts-relay/clients/mihomo-client.yaml`, `ts-relay/ts-relay-net.sh`, and dead `proton/*` lines in `.gitignore`. Hardened `ts-relay/ts-sni-relay.py` (fixed Python 3.14 `asyncio.start_server` `dualstack_ipv6` `TypeError` by binding via `socket.create_server(..., family=socket.AF_INET6, dualstack_ipv6=True)`). Fixed `ps -eo user:20=` in `ts-relay/install.sh` and deployed `ts-sni-relay.service` as unprivileged `ts-relay` user on `:443`. Fixed `ts-relay/clients/mihomo-tailscale.yaml` (`192.200.0.0/24`, `+.tailscale.com` direct Iranian UDP DNS) and verified with `mihomo -t`.
- **Phase 4 (Probes & Docs):** Expanded `mihomo/probe-mihomo.sh` (`Masque` type check, word-boundary `exclude-uid`, UDP DNS + journal check, `cloudflared` readiness with `user:20=`, and `ts-sni-relay` allow/drop/non-TLS EOF checks). Synchronized `mihomo/DECISIONS.md` (`ADR-010`), `mihomo/README.md`, `ts-relay/DECISIONS.md` (`ADR-003`), `ts-relay/README.md`, `ts-relay/SETUP.md`, `README.md`, `AGENTS.md`, and `CHANGELOG.md`.
- **QA Hotfix (V1–V3):**
  - **V1 (`mihomo/install-service.sh`):** Added `systemctl daemon-reload` before `cloudflared` `try-restart` so the `user.conf` drop-in is always reloaded before restart; tightened legacy `usque-warp-socks` retirement guard to check `-f /etc/systemd/system/usque-warp-socks.service`, `-e /usr/local/bin/usque`, or `-e /usr/local/bin/.usque-pr-sha` directly.
  - **V2 (`mihomo/probe-mihomo.sh`):** Replaced port-53 DNS UDP check with real non-port-53 UDP/123 SNTP round-trip probes (`udp_ntp_probe`) against `time.cloudflare.com` (`via-warp`) and `time.google.com` (`via-proton`) so `tun.dns-hijack` cannot short-circuit the check, plus fail-closed journal readability guard (`__JOURNAL_UNREADABLE__`).
  - **V3 (`ts-relay/ts-sni-relay.py`):** Enforced a single cumulative `HANDSHAKE_TIMEOUT` deadline (`loop.time() + HANDSHAKE_TIMEOUT`) across the ClientHello read loop, redeployed via `sudo bash ts-relay/install.sh`, and verified slow-trickle ClientHello termination in `11.0s`.
- **Code Reviewer Polish (N1–N3):** Applied N1 (`README.md` + `CHANGELOG.md` updated to describe non-port-53 UDP/123 SNTP probes and fail-closed journal check), N2 (`ts-relay/install.sh` `ps -eo user:20=`), and N3 (`README.md` fresh-host `/etc/usque/config.json` bootstrap note).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/.gitignore b/.gitignore
index fed2095..e0ef163 100644
--- a/.gitignore
+++ b/.gitignore
@@ -1,8 +1,4 @@
 # Secrets — never commit real keys or configs (placeholders only in repo).
-proton/proton.conf
-proton/*.bak
-proton/*.conf.bak
-proton/*.key
 *.key
 key.pem
 *.local.yaml
diff --git a/AGENTS.md b/AGENTS.md
index 2ee1065..b091c55 100644
--- a/AGENTS.md
+++ b/AGENTS.md
@@ -5,7 +5,7 @@

 ## Project

-Headless-Linux exit node: a single Mihomo process routes by domain — AI services, Google and Spotify exit via a Proton WireGuard outbound (US), everything else via Cloudflare WARP; the host is a Tailscale exit node so peers inherit the split. Full IPv4 + IPv6.
+Headless-Linux exit node: a single Mihomo process routes by domain — AI services, Google and Spotify exit via a Proton WireGuard outbound (US), everything else via Mihomo's native Cloudflare WARP MASQUE outbound (`type: masque`); the host is a Tailscale exit node so peers inherit the split. Full IPv4 + IPv6.
 Slices: `mihomo/` (routing layer: TUN, WireGuard outbounds, rules), `ts-relay/` (SNI relay on :443), `staging/` (third-party binaries + checksums).

 ## Core File Locations
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 5fc48c3..7c4af7a 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -25,6 +25,8 @@
 - Live cutover (2026-12-12): `via-warp` switched to a loopback SOCKS5 adapter (`usque socks`, MASQUE/443) run as system user `usque`; `tun.exclude-uid` excludes that UID, `/etc/usque` 750 and `config.json` 640 root:usque, `mihomo.service` ordered after the adapter (ADR-007).
 - `mihomo/install-service.sh` skips the binary download when the pinned version is already installed (a live TUN captured the download otherwise) and starts the WARP adapter.
 - `mihomo/probe-mihomo.sh`: per-domain exit proof via Cloudflare trace on the AI hosts (asserts a US exit), adapter liveness check, corrected TUN IPv6 check.
+- Task 06 (`ts-relay/` hardening): dual-stack unprivileged `ts-sni-relay.py` (`ts-relay` user, `CAP_NET_BIND_SERVICE`, strict RFC `*.tailscale.com` regex, `MAX_CONNS=256`, idle/handshake timeouts, live DNS permitting Mihomo fake-IP ranges).
+- Task 06 (`mihomo/probe-mihomo.sh`): expanded verification matrix with word-boundary `exclude-uid`, `via-warp` `Masque` type check, UDP DNS + journal check, `cloudflared` readiness check, and `ts-sni-relay` allow/drop/non-TLS EOF checks.

 ### Changed

@@ -33,9 +35,14 @@
 - `mihomo/DECISIONS.md` ADR-005 (full switch, secret assignment) and ADR-006 (transit capture, Docker bridge exclusion, WireGuard endpoint binding).
 - `README.md` rewritten for Mihomo-as-decision-maker with the `usque` MASQUE adapter; `AGENTS.md` slice list updated to add `mihomo/` and remove retired `proton/` and `usque/` slices.
 - Audit & harden (Task 04): fixed `default via` parsing in `usque/usque-up.sh`, installed `ssh-link.sh` + `usque-ssh-link.service` via `usque/install-root.sh` using `/etc/usque/ssh-link.sh`, enforced `set -euo pipefail` across all `*.sh`, consolidated `probe-split.sh` checks, removed duplicate `ts-relay-net.sh` call in `ts-relay/install.sh`, and synced `usque/README.md` + `usque/DECISIONS.md` (ADR-004).
+- Task 06 (native Mihomo WARP cutover): `via-warp` switched from `usque-warp-socks` SOCKS5 adapter to Mihomo's native `type: masque` outbound (`mihomo/render-mihomo-config.sh` parses `/etc/usque/config.json`, `ADR-010`), eliminating SOCKS5 UDP ASSOCIATE warnings and the PR #107 Go build chain.
+- Task 06 (`ts-relay/clients/mihomo-tailscale.yaml`): collapsed `192.200.0.101/32..109/32` into `192.200.0.0/24` and routed `+.tailscale.com` DNS to direct Iranian UDP servers to prevent `ts://tailscale` bootstrap deadlocks (`ADR-003`).
+- Task 06 docs sync: updated `mihomo/`, `ts-relay/`, `README.md`, and `AGENTS.md` to match the single-process Mihomo + unprivileged `ts-sni-relay` topology.

 ### Removed

 - Host-side legacy: `wg-quick@proton` drop-in and unit enablement, `usque-nativetun`, `usque-ssh-link`, `/usr/local/bin/usque`, `ssh-link.sh`, `ts-relay-net.sh`, `/etc/usque` hook scripts, custom fwmark rules `0x1`→100 and `0x2`→101, tables 100/101. Secrets (`proton.conf`, usque `config.json`) retained.
 - Repository legacy: `proton/` and `usque/` slices and `mihomo/provision-warp.sh` deleted; host `warp-profile.conf`, `wgcf` binary and `/root/wgcf-provision` removed (WARP WireGuard path proven unreachable, ADR-007/008).
 - Obsolete one-off/redundant scripts: `usque/finish-root.sh`, `usque/run-as-root.sh`, and `usque/smoke-root.sh` (checks merged into `usque/probe-split.sh`).
+- Task 06 (`usque-warp-socks` retirement): retired `mihomo/usque-warp-socks.service`, `/etc/systemd/system/usque-warp-socks.service`, `/usr/local/bin/usque`, and `/usr/local/bin/.usque-pr-sha` in favor of native Mihomo `type: masque`.
+- Task 06 (legacy Xray & `.gitignore` cleanup): deleted `ts-relay/server/config.json`, `ts-relay/server/xray.service`, `ts-relay/clients/mihomo-client.yaml`, `ts-relay/ts-relay-net.sh`, and dead `proton/*` `.gitignore` lines.
diff --git a/README.md b/README.md
index 166e6b9..9666420 100644
--- a/README.md
+++ b/README.md
@@ -1,48 +1,62 @@
 # vpn-split-exit

-Headless-Linux exit node where **Mihomo is the only routing decision maker**. Traffic is matched by domain (AI services, Google, Spotify) and sent through a Proton WireGuard outbound (US) or the WARP path; everything else goes through WARP. WARP itself is carried by a small `usque` MASQUE adapter because Cloudflare's WARP WireGuard endpoint is unreachable from this host (ADR-007). The host advertises itself as a **Tailscale exit node**, so peers inherit the same split. Full IPv4 + IPv6 on both exits.
+Headless-Linux exit node where **one Mihomo process** owns all routing and both upstream tunnels. Domain/SNI matching routes AI services, Google, and Spotify through a **Proton WireGuard** outbound (US), while all other traffic exits through a **native Cloudflare WARP MASQUE** outbound (`type: masque`). The host advertises itself as a **Tailscale exit node**, so peers inherit the split. Full IPv4 + IPv6 on both exits.

-## How it works
+## How It Works

 ```
 host apps ─┐
-Tailscale  ├─► mihomo0 TUN (rule 9000 / table 2022) ─┬─► via-proton  (WireGuard, US)   AI · Google · Spotify
-transit ───┘                                          ├─► via-warp    (SOCKS5 → usque MASQUE) everything else
-                                                      │    via-physical(ens3)  replies for public :22 · :443
-                                                      └─► via-tailscale(tailscale0) 100.64.0.0/10 · *.ts.net
+Tailscale  ├─► mihomo0 TUN (rule 9000 / table 2022) ─┬─► via-proton    (type: wireguard, US) AI · Google · Spotify
+Docker ────┘                                          ├─► via-warp      (type: masque, 443/QUIC) everything else
+                                                      ├─► via-physical  (ens3) replies for public :22 · :443
+                                                      └─► via-tailscale (tailscale0) 100.64.0.0/10 · *.ts.net
 ```

-- No kernel WireGuard interfaces, no custom iptables marks, no hook scripts at runtime.
-- Inbound delivery to local services is unaffected; replies are pinned out of `ens3` by `SRC-PORT` rules.
-- Tailscale exit-node transit is captured and routed by the same rules.
-- Docker bridges are captured at TUN ingress (`include-interface`), so container traffic itself follows the same rules; loopback-bound published ports are unaffected (ADR-008).
+- Single-process routing: no kernel WireGuard interfaces, no `usque-warp-socks` sidecar, no custom iptables marks.
+- Inbound services (`sshd` `:22`, `ts-sni-relay` `:443`) receive locally and pin replies to `ens3` via `SRC-PORT` rules.
+- Tailscale exit-node transit and Docker bridge egress (`tun.include-interface`) are captured into `mihomo0` and routed by the same domain rules; loopback-bound published ports are unaffected (ADR-008).
+- `cloudflared` runs as dedicated system user `cloudflared` (UID in `tun.exclude-uid`) so its QUIC tunnel dials bypass the TUN.

 ## Layout

-- `mihomo/` — the routing brain (renderer, installer, systemd units, probe). See `mihomo/README.md` + `mihomo/DECISIONS.md`.
-- `ts-relay/` — TLS SNI relay for `*.tailscale.com` on `:443` (still required; Mihomo has no SNI relay listener). See `ts-relay/README.md` + `ts-relay/DECISIONS.md`.
-- WARP transport: `usque-warp-socks.service` (MASQUE on 443/QUIC → local SOCKS5). Cloudflare's WARP WireGuard endpoint is blocked from this host, so WARP rides MASQUE; Mihomo still owns routing (ADR-007).
-- `staging/` — third-party release artifacts + `checksums.txt` (usque, mihomo). Binaries are gitignored.
+- `mihomo/` — routing brain (renderer, installer, systemd unit, unified probe). See `mihomo/README.md` and `mihomo/DECISIONS.md`.
+- `ts-relay/` — hardened unprivileged dual-stack TLS SNI relay for `*.tailscale.com` on `:443` + phone client config. See `ts-relay/README.md` and `ts-relay/DECISIONS.md`.
+- `staging/` — pinned checksums (`checksums.txt`) and `DECISIONS.md`. Binaries are gitignored.
 - `tasks/` — Kanban task files (source of truth).

-## Quick start (fresh host)
-
-1. Place a Proton WireGuard config at `/etc/wireguard/proton.conf` (mode 600; never commit it anywhere).
-2. `DRY_RUN=1 bash mihomo/render-mihomo-config.sh` — masked preview, no root.
-3. `sudo bash mihomo/install-service.sh` — installs Mihomo + the `usque` WARP adapter + real config (rendered under sudo) + units; restarts if already running. If it reports a missing WARP account, run `sudo usque --config /etc/usque/config.json register -a -n split-warp` and re-run this step.
-4. Open a new SSH session, then `sudo systemctl enable --now mihomo.service`.
-5. `bash mihomo/probe-mihomo.sh` — full verification matrix.
-
-## Verification
-
-- `bash mihomo/probe-mihomo.sh` — TUN, rule 9000, per-exit traces (v4+v6), AI/Google/Spotify chains, listeners, Tailscale, Docker.
-- `DRY_RUN=1 bash mihomo/render-mihomo-config.sh` — config shape without secrets.
-- Root-only checks (`wg` is gone; these replace it): `sudo -n stat` on secret files, `ip rule`, `journalctl -u mihomo`.
-
-## Safety
-
-- `/etc/wireguard/proton.conf` and `/etc/usque/config.json` hold private keys (`600 root:root` / `640 root:usque`, never printed, never read by agents).
-- `/etc/mihomo/config.yaml` is the only rendered secret file (`600`), produced by a Manager-run render.
-- Rotating a leaked Proton config means generating a new one in the Proton panel and re-running the install.
-- Hands never `git add/commit/push`; the Manager pushes after reviewing `git status`.
+## Fresh-Host Installation Runbook
+
+1. **Credentials (root-owned, never committed):**
+   - Place Proton WireGuard config at `/etc/wireguard/proton.conf` (`chmod 600`).
+   - Place WARP MASQUE credentials at `/etc/usque/config.json` (`chmod 600` or `640`).
+   - If running Cloudflare Tunnel, place its token at `/etc/cloudflared/token`.
+2. **Preview rendered config (no root, secrets masked):**
+   ```bash
+   DRY_RUN=1 bash mihomo/render-mihomo-config.sh
+   ```
+3. **Install & start Mihomo (Proton WG + native WARP MASQUE + `cloudflared` UID exclusion):**
+   ```bash
+   sudo bash mihomo/install-service.sh
+   ```
+   On a fresh host where `mihomo.service` is not yet active, open a second SSH session to confirm no lockout, then run:
+   ```bash
+   sudo systemctl enable --now mihomo.service
+   ```
+4. **Install & start `ts-sni-relay` (`:443` as unprivileged `ts-relay` user):**
+   ```bash
+   sudo bash ts-relay/install.sh
+   ```
+5. **Enable Tailscale exit node (if not already advertised):**
+   ```bash
+   sudo tailscale up --advertise-exit-node
+   ```
+6. **Run full verification matrix:**
+   ```bash
+   bash mihomo/probe-mihomo.sh
+   ```
+
+## Verification & Safety
+
+- `bash mihomo/probe-mihomo.sh` — verifies `mihomo0` + IPv6 + rule 9000, retired kernel/`usque` units, `via-warp` `Masque` outbound, Proton US + WARP v4/v6 exits, AI/Google/Spotify chains, UDP DNS + clean journal, `cloudflared` readiness, `ts-sni-relay` allow/drop/non-TLS EOF, container transit, and external `:22`/`:443` reachability.
+- `/etc/wireguard/proton.conf`, `/etc/usque/config.json`, `/etc/cloudflared/token`, and `/etc/mihomo/config.yaml` are never committed or read by agents.
 - Rollback: `sudo systemctl disable --now mihomo.service` returns the host to raw direct egress.
diff --git a/mihomo/DECISIONS.md b/mihomo/DECISIONS.md
index 913ee1b..535a588 100644
--- a/mihomo/DECISIONS.md
+++ b/mihomo/DECISIONS.md
@@ -225,3 +225,18 @@ default-path UDP to the US exit.
 Python ASSOCIATE client via the production adapter, plus Mihomo path).
 Supply chain now includes an unmerged upstream PR — revisit when usque
 ships a release containing the fix, then pin that release instead.
+
+## ADR-010 (2026-12-12): Native Mihomo type: masque replaces usque SOCKS5 adapter
+
+> Note: supersedes ADR-007 and ADR-009 (retires `usque-warp-socks.service` and PR #107 Go build).
+
+**Status:** Accepted (empirical Phase 1 Branch A).
+
+**Context:** Live host audit showed `usque-warp-socks.service` logging repeated `udp address 127.0.0.1:PORT is not associated with tcp` warnings and occasional `write: broken pipe` errors, while requiring an out-of-tree Go build from PR #107. Phase 1 empirical testing on installed `mihomo v1.19.34` (`adapter/outbound/masque.go`) proved Mihomo natively supports `type: masque` outbounds (ECDSA base64 DER `private-key` and `public-key`, `ip`, `ipv6`, `mtu: 1280`, `udp: true`, `ip-version: dual`, `interface-name: ens3`). Isolated `/tmp` testing passed IPv4 (`warp=on`), IPv6 (`2a09:bac1:...`), and UDP DNS (`1.1.1.1:53`).
+
+**Decision:**
+- `mihomo/render-mihomo-config.sh` parses `/etc/usque/config.json` (stripping PEM headers from `endpoint_pub_key` and `private_key`) and emits `via-warp` as `type: masque` directly inside Mihomo.
+- `mihomo/install-service.sh` and `mihomo/mihomo.service` drop the `usque-warp-socks` dependency and Go PR #107 build chain, retiring `usque-warp-socks.service` and `/usr/local/bin/usque` after `mihomo -t` passes.
+- `tun.exclude-uid` retains `cloudflared` only; `via-warp` binds `interface-name: ens3` for endpoint loop avoidance.
+
+**Consequences:** Single-process Mihomo owns both Proton WireGuard and Cloudflare WARP MASQUE with zero SOCKS5 UDP ASSOCIATE warnings and no external Go build supply-chain dependency. Rollback is reverting to the prior commit and re-running `install-service.sh`.
diff --git a/mihomo/README.md b/mihomo/README.md
index a5efa7c..ba590d1 100644
--- a/mihomo/README.md
+++ b/mihomo/README.md
@@ -11,11 +11,10 @@ DNS + TLS/QUIC sniffing), and exits through:

 - `via-proton` — native userspace WireGuard to Proton (US), keys from
   `/etc/wireguard/proton.conf` at render time.
-- `via-warp` — SOCKS5 to the local WARP adapter (`127.0.0.1:40000`), because
-  Cloudflare's WARP WireGuard endpoint is unreachable from this host;
-  `usque` carries WARP over MASQUE (443/QUIC) (DECISIONS ADR-007).
+- `via-warp` — native Mihomo `type: masque` outbound (443/QUIC), credentials
+  from `/etc/usque/config.json` at render time (DECISIONS ADR-010).

-Mihomo decides every route; the adapter only transports WARP.
+Mihomo decides every route and transports both tunnels in one process.

 ## Routing contract

@@ -28,12 +27,12 @@ Mihomo decides every route; the adapter only transports WARP.
 | TCP :443 relay replies | Physical `ens3` | `SRC-PORT,443` rule after the `100.64.0.0/10` tailscale rule, so Tailscale-peer 443 replies stay on `tailscale0` |
 | Tailscale CGNAT + `*.ts.net` | `tailscale0` | dedicated outbound; exit-node transit is **captured** by TUN and routed by the same rules (ADR-006) |
 | Docker containers | via Mihomo rules | bridges in `tun.include-interface`: container egress transits TUN (ADR-008); loopback-bound published ports unaffected |
-| Everything else | WARP via SOCKS5 adapter | `MATCH,via-warp` |
+| Everything else | WARP via native MASQUE | `MATCH,via-warp` |

-`via-proton` is a native `type: wireguard` userspace outbound; `via-warp` is
-`type: socks5` pointing at the local WARP adapter (ADR-007). Real keys exist
-only in the root-owned `/etc/mihomo/config.yaml` (mode 600) rendered by the
-Manager-run render step. Dry-runs are always masked.
+Both `via-proton` (`type: wireguard`) and `via-warp` (`type: masque`) run
+natively inside Mihomo (ADR-010). Real keys exist only in the root-owned
+`/etc/mihomo/config.yaml` (mode 600) rendered by the Manager-run render step.
+Dry-runs are always masked.

 ## IPv6 (full dual-stack required)

@@ -50,13 +49,12 @@ the complete flag set is mandatory (see DECISIONS ADR-002):

 | File | Role |
 |---|---|
-| `render-mihomo-config.sh` | Generates `/etc/mihomo/config.yaml` from `PROTON_CONF` (dummy fallback is preview-only; real render refuses dummy keys); auto-detects ens3 subnet + Docker bridges + adapter UIDs; `DRY_RUN=1` prints masked config; surfaces `mihomo -t` failure output |
-| `usque-warp-socks.service` | WARP transport adapter: `usque socks` (MASQUE) on `127.0.0.1:40000`, runs as user `usque` (ADR-007) |
+| `render-mihomo-config.sh` | Generates `/etc/mihomo/config.yaml` from `PROTON_CONF` and `USQUE_CONF` (dummy fallback is preview-only; real render refuses dummy keys); auto-detects ens3 subnet + Docker bridges + `cloudflared` UID; `DRY_RUN=1` prints masked config; surfaces `mihomo -t` failure output |
 | `cloudflared-user.conf` | systemd drop-in: runs cloudflared as user `cloudflared` (UID excluded from TUN, ADR-008) |
 | `config.example.yaml` | Generated shape (static example, dummy keys only) |
-| `install-service.sh` | Root install: Mihomo pinned binary (checksum) + usque adapter built from pinned PR #107 commit (release-binary fallback), render, `-t` validate, unit install, **restarts if already running** |
+| `install-service.sh` | Root install: Mihomo pinned binary (checksum), render, `-t` validate, unit install, retires legacy `usque-warp-socks.service`, **restarts if already running** |
 | `mihomo.service` | systemd unit template (installs to `/etc/systemd/system/mihomo.service`) |
-| `probe-mihomo.sh` | Post-enable verification matrix |
+| `probe-mihomo.sh` | Post-enable verification matrix (TUN, Proton, native MASQUE, UDP, `cloudflared`, `ts-sni-relay`) |

 ## Operations

@@ -67,8 +65,8 @@ DRY_RUN=1 bash mihomo/render-mihomo-config.sh
 # One-shot install + validate + restart (idempotent, self-diagnosing)
 sudo bash mihomo/install-service.sh

-# Verify (adapter must be active; it is started by install-service.sh)
-systemctl is-active usque-warp-socks.service mihomo.service
+# Verify
+systemctl is-active mihomo.service
 bash mihomo/probe-mihomo.sh

 # Rollback -> raw direct egress
@@ -83,9 +81,9 @@ sudo systemctl disable --now mihomo.service
   at render) with `auto-redirect: false`, so container transit is routed
   into the TUN and handled by the same rules (ADR-008). `tailscale0` is
   captured the same way (ADR-006).
-- `tun.exclude-uid` lists the `usque` adapter and `cloudflared` UIDs, so their own upstream dials (MASQUE, QUIC to the edge) bypass the TUN instead of looping into the default route (ADR-007/008).
-- `via-proton` binds `interface-name: ens3` so endpoint dials bypass the
-  TUN table (loop avoidance, ADR-006).
+- `tun.exclude-uid` lists the `cloudflared` UID, so its upstream QUIC dials to the edge bypass the TUN instead of looping into the default outbound (ADR-008/010).
+- `via-proton` and `via-warp` both bind `interface-name: ens3` so endpoint dials bypass the
+  TUN table (loop avoidance, ADR-006/010).
 - `route-exclude-address` always contains the physical subnet and Docker
   bridge networks — host→container traffic must never enter the TUN.
 - Rule order is priority: physical/Tailscale guards first, AI/Google/
diff --git a/mihomo/config.example.yaml b/mihomo/config.example.yaml
index f6cd69a..502361f 100644
--- a/mihomo/config.example.yaml
+++ b/mihomo/config.example.yaml
@@ -20,9 +20,9 @@ tun:
   inet6-address: [fdfe:dcba:9876::1/126]
   dns-hijack: [any:53, tcp://any:53]
   # auto-detected at render: lo + tailscale0 + docker bridges (ADR-008)
-  # example shape only — real UIDs come from `id -u usque` / `id -u cloudflared`
+  # example shape only — real UID comes from `id -u cloudflared`
   include-interface: [lo, tailscale0, docker0]
-  exclude-uid: [1001, 1002]
+  exclude-uid: [1001]
   route-exclude-address:
     - 192.168.10.0/24 # placeholder: physical subnet, auto-detected at render
     - 172.17.0.0/16 # placeholder: docker bridge nets, auto-detected at render
@@ -81,10 +81,17 @@ proxies:
         public-key: AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
         allowed-ips: ['0.0.0.0/0', '::/0']
   - name: via-warp
-    type: socks5
-    server: 127.0.0.1
-    port: 40000
+    type: masque
+    interface-name: ens3
+    server: 162.159.198.1
+    port: 443
+    private-key: AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
+    public-key: AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
+    ip: 172.16.0.2
+    ipv6: 2606:4700:110::2
+    mtu: 1280
     udp: true
+    ip-version: dual
   - {name: via-physical, type: direct, interface-name: ens3}
   - {name: via-tailscale, type: direct, interface-name: tailscale0}

diff --git a/mihomo/install-service.sh b/mihomo/install-service.sh
index 0f9a412..979d0b2 100755
--- a/mihomo/install-service.sh
+++ b/mihomo/install-service.sh
@@ -38,83 +38,17 @@ fi

 install -d -m 0700 /etc/mihomo /etc/mihomo/rules

-# WARP egress adapter: Cloudflare's WireGuard endpoint (UDP 2408) is blocked
-# from this host, so WARP rides MASQUE (443/QUIC) exposed as a local SOCKS5
-# proxy; Mihomo still owns every routing decision. See DECISIONS ADR-007/009.
-# UDP: released usque builds reject standard SOCKS5 UDP ASSOCIATE clients
-# (upstream issue #105, association keyed by ip:port); PR #107 fixes the bind
-# check, so the adapter is built from that pinned commit. The release binary
-# remains only as a build-failure fallback (TCP fine, UDP ASSOCIATE broken).
-USQUE_PR_SHA="79e3848a0060a054abbdccf24ea12f18524bb616"
-USQUE_STAMP="/usr/local/bin/.usque-pr-sha"
-GO_TARBALL="go1.27.5.linux-amd64.tar.gz"
-GO_SHA256="174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91"
-USQUE_SHA="4117e20695078af9c11edecd1a826c009bbc7ea0b7f64458612b4198910bc313"
-USQUE_ASSET="usque_4.2.1_linux_amd64.zip"
-USQUE_URL="https://github.com/Diniboy1123/usque/releases/download/v4.2.1/${USQUE_ASSET}"
-
-install_usque_fallback() {
-  UZ="$TMP_DIR/$USQUE_ASSET"
-  command -v unzip >/dev/null 2>&1 || { echo "ERROR: unzip not installed; cannot extract $USQUE_ASSET" >&2; return 1; }
-  echo "Installing WARP MASQUE adapter (release fallback, $USQUE_ASSET) ..."
-  if [ -f "$REPO_ROOT/staging/$USQUE_ASSET" ]; then
-    cp "$REPO_ROOT/staging/$USQUE_ASSET" "$UZ"
-  else
-    curl -fsSL -m 300 -o "$UZ" "$USQUE_URL"
-  fi
-  printf '%s  %s\n' "$USQUE_SHA" "$UZ" | sha256sum -c -
-  unzip -o -q "$UZ" usque -d "$TMP_DIR"
-  install -m 0755 "$TMP_DIR/usque" /usr/local/bin/usque
-  rm -f "$USQUE_STAMP"
-  echo "Installed /usr/local/bin/usque (release fallback)"
-}
-
-# Build the WARP MASQUE adapter from pinned commit $USQUE_PR_SHA (upstream PR #107).
-# Why direct SHA / PR-ref fetch instead of --branch: branch names disappear after
-# PR merge or cleanup, which would silently force a fallback to the release binary.
-# Edge case: verify checked-out HEAD matches $USQUE_PR_SHA before running go build.
-# Assumptions: curl and git exist on PATH; Go archive integrity is verified by $GO_SHA256.
-build_usque_pr() {
-  echo "Building WARP adapter from usque PR #107 @ $USQUE_PR_SHA ..."
-  command -v git >/dev/null 2>&1 || { echo "WARN: git not installed; cannot build PR107" >&2; return 1; }
-  curl -fsSL -m 600 -o "$TMP_DIR/$GO_TARBALL" "https://go.dev/dl/$GO_TARBALL" || return 1
-  printf '%s  %s\n' "$GO_SHA256" "$TMP_DIR/$GO_TARBALL" | sha256sum -c - >/dev/null || return 1
-  tar -xzf "$TMP_DIR/$GO_TARBALL" -C "$TMP_DIR" || return 1
-  mkdir -p "$TMP_DIR/usque-src"
-  git -C "$TMP_DIR/usque-src" init --quiet || return 1
-  git -C "$TMP_DIR/usque-src" remote add origin https://github.com/Diniboy1123/usque.git || return 1
-  # Fetch the exact commit directly first; fall back to the immutable GitHub PR ref if direct SHA fetch is rejected.
-  if ! git -C "$TMP_DIR/usque-src" fetch --quiet --depth 1 origin "$USQUE_PR_SHA"; then
-    git -C "$TMP_DIR/usque-src" fetch --quiet --depth 1 origin refs/pull/107/head || return 1
-  fi
-  git -C "$TMP_DIR/usque-src" checkout --quiet FETCH_HEAD || return 1
-  # Hard supply-chain gate: abort build if checked-out HEAD does not match the pinned SHA.
-  [ "$(git -C "$TMP_DIR/usque-src" rev-parse HEAD)" = "$USQUE_PR_SHA" ] || return 1
-  (cd "$TMP_DIR/usque-src" && env PATH="$TMP_DIR/go/bin:$PATH" GOPATH="$TMP_DIR/gopath" GOCACHE="$TMP_DIR/gocache" GOTOOLCHAIN=local CGO_ENABLED=0 go build -o "$TMP_DIR/usque" .) || return 1
-  install -m 0755 "$TMP_DIR/usque" /usr/local/bin/usque || return 1
-  printf '%s\n' "$USQUE_PR_SHA" > "$USQUE_STAMP"
-  echo "Installed PR107-built /usr/local/bin/usque"
-}
-
-if [ "$(cat "$USQUE_STAMP" 2>/dev/null || true)" = "$USQUE_PR_SHA" ] && [ -x /usr/local/bin/usque ]; then
-  echo "WARP MASQUE adapter (PR107 @$USQUE_PR_SHA) already installed"
-elif build_usque_pr; then
-  :
-else
-  echo "WARN: PR107 source build failed; falling back to release binary (UDP ASSOCIATE limitation applies)" >&2
-  install_usque_fallback
-fi
+# WARP egress uses Mihomo's native type: masque outbound (ADR-010) reading
+# root-owned /etc/usque/config.json; no separate usque-warp-socks daemon.
 [ -r /etc/usque/config.json ] || {
-  echo "ERROR: /etc/usque/config.json missing (WARP account data). Run: sudo usque refresh/register" >&2
+  echo "ERROR: /etc/usque/config.json missing (WARP MASQUE account data)." >&2
   exit 1
 }
-# Service users must exist before any chown below (fresh-host safe).
-for _su in usque cloudflared; do
-  if ! id -u "$_su" >/dev/null 2>&1; then
-    useradd --system --no-create-home --shell /usr/sbin/nologin "$_su"
-    echo "Created system user: $_su"
-  fi
-done
+# Service user must exist before any chown below (fresh-host safe).
+if ! id -u cloudflared >/dev/null 2>&1; then
+  useradd --system --no-create-home --shell /usr/sbin/nologin cloudflared
+  echo "Created system user: cloudflared"
+fi
 install -d -m 0755 /etc/systemd/system/cloudflared.service.d
 install -m 0644 "$SCRIPT_DIR/cloudflared-user.conf" /etc/systemd/system/cloudflared.service.d/user.conf
 if [ -f /etc/cloudflared/token ]; then
@@ -126,23 +60,13 @@ if [ -d /etc/cloudflared ]; then
   chmod 0750 /etc/cloudflared || true
 fi

-# The adapter runs unprivileged: it needs to traverse the directory and read
-# the account file, and nothing more.
-install -d -m 0750 -o root -g usque /etc/usque
-chown root:usque /etc/usque/config.json
-chmod 0640 /etc/usque/config.json
-install -m 0644 "$SCRIPT_DIR/usque-warp-socks.service" /etc/systemd/system/usque-warp-socks.service
 systemctl daemon-reload
-systemctl enable --now usque-warp-socks.service
-systemctl try-restart usque-warp-socks.service || true
-sleep 1
-echo "WARP adapter: $(systemctl is-active usque-warp-socks.service)"
 if systemctl is-active --quiet cloudflared.service 2>/dev/null; then
   systemctl try-restart cloudflared.service || true
   echo "cloudflared picked up new user/exclusions: $(systemctl is-active cloudflared.service)"
 fi

-echo "Rendering real config (Proton conf from renderer defaults; WARP via local SOCKS5 adapter) ..."
+echo "Rendering real config (Proton WG + native WARP MASQUE) ..."
 if ! OUT=/etc/mihomo/config.yaml MIHOMO_BIN=/usr/local/bin/mihomo bash "$SCRIPT_DIR/render-mihomo-config.sh"; then
   cat >&2 <<'RENDER_FAIL'
 ERROR: render step failed; unit was NOT installed and routing was NOT enabled.
@@ -160,6 +84,14 @@ install -m 0644 "$SCRIPT_DIR/mihomo.service" /etc/systemd/system/mihomo.service
 systemctl daemon-reload
 echo "Unit installed: /etc/systemd/system/mihomo.service"

+# Retire legacy usque-warp-socks.service now that new config passed mihomo -t (ADR-010).
+if [ -f /etc/systemd/system/usque-warp-socks.service ] || [ -e /usr/local/bin/usque ] || [ -e /usr/local/bin/.usque-pr-sha ]; then
+  systemctl disable --now usque-warp-socks.service >/dev/null 2>&1 || true
+  rm -f /etc/systemd/system/usque-warp-socks.service /usr/local/bin/usque /usr/local/bin/.usque-pr-sha
+  systemctl daemon-reload
+  echo "Retired legacy usque-warp-socks.service and /usr/local/bin/usque"
+fi
+
 if [ "$(systemctl is-active mihomo.service 2>/dev/null)" = "active" ]; then
   systemctl restart mihomo.service
   sleep 2
diff --git a/mihomo/mihomo.service b/mihomo/mihomo.service
index 1f7bf7d..bcf2e7e 100644
--- a/mihomo/mihomo.service
+++ b/mihomo/mihomo.service
@@ -1,7 +1,7 @@
 [Unit]
 Description=Mihomo TUN domain routing (full-switch)
-After=network-online.target usque-warp-socks.service
-Wants=network-online.target usque-warp-socks.service
+After=network-online.target
+Wants=network-online.target

 [Service]
 Type=simple
diff --git a/mihomo/probe-mihomo.sh b/mihomo/probe-mihomo.sh
index 9443939..262a219 100755
--- a/mihomo/probe-mihomo.sh
+++ b/mihomo/probe-mihomo.sh
@@ -21,17 +21,18 @@ if ip rule show | grep -q '9000:'; then pass "auto-route rule 9000 present"; els
 echo "== Kernel coexistence (must be absent) =="
 if [ "$(systemctl is-active wg-quick@proton.service 2>/dev/null)" = "active" ]; then fail "wg-quick@proton active: duplicate Proton key (full-switch forbids it)"; else pass "kernel proton unit inactive"; fi
 if [ "$(systemctl is-active usque-nativetun.service 2>/dev/null)" = "active" ]; then fail "usque-nativetun active: duplicate default path"; else pass "kernel usque tunnel unit inactive"; fi
+if [ "$(systemctl is-active usque-warp-socks.service 2>/dev/null)" = "active" ]; then fail "usque-warp-socks active: legacy SOCKS5 adapter should be retired"; else pass "usque-warp-socks retired/inactive"; fi
 for f in /etc/usque /etc/usque/config.json; do
   mode="$(stat -c '%a %U:%G' "$f" 2>/dev/null || sudo -n stat -c '%a %U:%G' "$f" 2>/dev/null || echo MISSING)"
   case "$f:$mode" in
-    /etc/usque:750\ root:usque|/etc/usque/config.json:640\ root:usque) pass "$f perms $mode" ;;
-    *) fail "$f perms $mode (expected 750 root:usque dir / 640 root:usque file)" ;;
+    /etc/usque:750\ root:usque|/etc/usque:700\ root:root|/etc/usque/config.json:640\ root:usque|/etc/usque/config.json:600\ root:root) pass "$f perms $mode" ;;
+    *) fail "$f perms $mode (expected restricted root-owned perms)" ;;
   esac
 done

-echo "== WARP egress adapter (usque MASQUE) =="
-if [ "$(systemctl is-active usque-warp-socks.service 2>/dev/null)" = "active" ]; then pass "usque-warp-socks active"; else fail "usque-warp-socks not active (WARP default path dead)"; fi
-if curl -sk -m 20 --socks5-hostname 127.0.0.1:40000 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -q '^warp=on'; then pass "adapter reaches WARP (warp=on)"; else fail "adapter not reaching WARP"; fi
+echo "== Native Mihomo WARP (type: masque) =="
+_warp_type="$(curl -fsS -m 5 http://127.0.0.1:9090/proxies/via-warp 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("type",""))' 2>/dev/null || true)"
+if [ "$_warp_type" = "Masque" ]; then pass "via-warp outbound type=Masque"; else fail "via-warp outbound type='${_warp_type:-missing}', expected Masque"; fi

 echo "== Egress: default must be WARP/FR via Mihomo MATCH =="
 TRACE="$(curl -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
@@ -115,15 +116,14 @@ case "$CODE6" in 200|301|302) pass "IPv6 Google reachable via-proton (HTTP $CODE
 echo "== Container transit + UID exclusions =="
 rules_now="$(ip rule show)"
 if printf '%s' "$rules_now" | grep -qE 'iif (br-|docker0|tailscale0)'; then pass "bridge+tailscale ingress routed to TUN (include-interface)"; else fail "no bridge/tailscale iif rules (transit not captured)"; fi
-_u1="$(id -u usque 2>/dev/null || echo '')"
-_u2="$(id -u cloudflared 2>/dev/null || echo '')"
+_u_cf="$(id -u cloudflared 2>/dev/null || echo '')"
 # NOTE: reading the live config needs root (mode 600). Without sudo this
 # fails closed (FAIL below), by design.
 _cfg_uids="$(sudo -n grep -m1 'exclude-uid' /etc/mihomo/config.yaml 2>/dev/null || true)"
-if [ -n "$_cfg_uids" ] && [ -n "$_u1" ] && [ -n "$_u2" ] && printf '%s' "$_cfg_uids" | grep -q "$_u1" && printf '%s' "$_cfg_uids" | grep -q "$_u2"; then
-  pass "exclude-uid covers usque($_u1)+cloudflared($_u2)"
+if [ -n "$_cfg_uids" ] && [ -n "$_u_cf" ] && printf '%s' "$_cfg_uids" | grep -qw "$_u_cf"; then
+  pass "exclude-uid covers cloudflared($_u_cf)"
 else
-  fail "exclude-uid missing adapter UIDs (config: ${_cfg_uids:-unreadable})"
+  fail "exclude-uid missing cloudflared UID (config: ${_cfg_uids:-unreadable})"
 fi
 CNAME="$(docker ps --filter "name=${PROBE_CONTAINER:-parse}" --format '{{.Names}}' 2>/dev/null | head -1)"
 if [ -n "$CNAME" ]; then
@@ -136,6 +136,73 @@ else
   warn "no parse container found for egress test"
 fi

+echo "== UDP end-to-end (mihomo0 -> via-proton + via-warp) =="
+# Probe non-port-53 UDP (SNTP/123) so tun.dns-hijack ([any:53]) cannot
+# short-circuit the check with a local fake-IP response.
+udp_ntp_probe() {
+  local host="$1" label="$2"
+  if HOST="$host" python3 -c '
+import os, socket
+s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
+s.settimeout(6.0)
+s.sendto(b"\x1b" + b"\x00" * 47, (os.environ["HOST"], 123))
+data, _ = s.recvfrom(128)
+assert len(data) >= 48
+s.close()
+' 2>/dev/null; then
+    pass "real UDP/123 round-trip via $label ($host)"
+  else
+    fail "real UDP/123 round-trip failed via $label ($host)"
+  fi
+}
+udp_ntp_probe "time.cloudflare.com" "via-warp"
+udp_ntp_probe "time.google.com" "via-proton"
+_jout="$(journalctl -u mihomo --since "5 minutes ago" --no-pager 2>/dev/null || sudo -n journalctl -u mihomo --since "5 minutes ago" --no-pager 2>/dev/null || echo "__JOURNAL_UNREADABLE__")"
+if [ "$_jout" = "__JOURNAL_UNREADABLE__" ]; then
+  fail "mihomo journal unreadable (cannot verify zero warning/error/fatal)"
+elif printf '%s\n' "$_jout" | grep -qE 'level=(warning|error|fatal)'; then
+  fail "mihomo journal has warning/error/fatal in last 5m"
+else
+  pass "mihomo journal clean (no warning/error/fatal in last 5m)"
+fi
+
+echo "== cloudflared tunnel =="
+if [ "$(systemctl is-active cloudflared.service 2>/dev/null)" = "active" ]; then pass "cloudflared.service active"; else fail "cloudflared.service not active"; fi
+if ps -eo user:20=,comm= | awk '$2=="cloudflared"{print $1; exit}' | grep -qx 'cloudflared'; then
+  pass "cloudflared running as user cloudflared"
+else
+  fail "cloudflared not running as user cloudflared"
+fi
+_cf_ready="$(curl -fsS -m 5 http://127.0.0.1:20241/ready 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("readyConnections",0))' 2>/dev/null || echo 0)"
+if [ "$_cf_ready" -ge 1 ] 2>/dev/null; then
+  pass "cloudflared readyConnections=$_cf_ready"
+else
+  fail "cloudflared readyConnections=$_cf_ready (<1)"
+fi
+
+echo "== ts-sni-relay (:443) =="
+if [ "$(systemctl is-active ts-sni-relay.service 2>/dev/null)" = "active" ]; then pass "ts-sni-relay.service active"; else fail "ts-sni-relay.service not active"; fi
+if ps -eo user:20=,args= | awk '/ts-sni-relay\.py/{print $1; exit}' | grep -qx 'ts-relay'; then
+  pass "ts-sni-relay running as user ts-relay"
+else
+  fail "ts-sni-relay not running as user ts-relay"
+fi
+if curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 'https://controlplane.tailscale.com:443/key?v=130' 2>/dev/null | grep -q 'mkey'; then
+  pass "ts-sni-relay allows *.tailscale.com"
+else
+  fail "ts-sni-relay failed *.tailscale.com passthrough"
+fi
+if curl -m 5 -sk --resolve example.com:443:127.0.0.1 'https://example.com:443/' >/dev/null 2>&1; then
+  fail "ts-sni-relay accepted disallowed SNI example.com"
+else
+  pass "ts-sni-relay drops disallowed SNI"
+fi
+if python3 -c 'import socket; s=socket.create_connection(("127.0.0.1",443),timeout=5); s.sendall(b"GET / HTTP/1.1\r\n\r\n"); assert s.recv(1024)==b""; s.close()' 2>/dev/null; then
+  pass "ts-sni-relay drops non-TLS garbage with immediate EOF"
+else
+  fail "ts-sni-relay did not drop non-TLS garbage cleanly"
+fi
+
 echo "== SSH / Tailscale / Docker =="
 ss -tln 2>/dev/null | grep -qE ':22\s' && pass "sshd listening on :22" || fail "sshd not listening"
 ss -tln 2>/dev/null | grep -qE ':443\s' && pass "relay listening on :443" || fail "relay not listening on :443"
diff --git a/mihomo/render-mihomo-config.sh b/mihomo/render-mihomo-config.sh
index fe9d957..ba07f40 100755
--- a/mihomo/render-mihomo-config.sh
+++ b/mihomo/render-mihomo-config.sh
@@ -1,7 +1,7 @@
 #!/usr/bin/env bash
 # Sibling Docs: mihomo/README.md | Decisions: mihomo/DECISIONS.md
 # Generates the full-switch Mihomo config (Proton as a native WireGuard
-# outbound, WARP via the local MASQUE SOCKS5 adapter; real keys only in the
+# outbound, WARP as a native Mihomo MASQUE outbound; real keys only in the
 # root-owned render). DRY_RUN=1 prints masked config.
 set -euo pipefail

@@ -20,6 +20,7 @@ TUN_STACK="${TUN_STACK:-mips}"
 AUTO_REDIRECT="${AUTO_REDIRECT:-false}"
 STRICT_ROUTE="${STRICT_ROUTE:-false}"
 PROTON_CONF="${PROTON_CONF:-/etc/wireguard/proton.conf}"
+USQUE_CONF="${USQUE_CONF:-/etc/usque/config.json}"
 DUMMY_KEY="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
 P_PRIV="$DUMMY_KEY"
 P_PUB="$DUMMY_KEY"
@@ -28,6 +29,13 @@ P_IP6="2a07:b944::2:2/128"
 P_SERVER="146.70.230.130"
 P_PORT="51820"
 P_MTU="1420"
+W_PRIV="$DUMMY_KEY"
+W_PUB="$DUMMY_KEY"
+W_IP4="172.16.0.2"
+W_IP6="2606:4700:110::2"
+W_SERVER="162.159.198.1"
+W_PORT="443"
+W_MTU="1280"

 parse_proton() {
   [ -r "$PROTON_CONF" ] || return 0
@@ -54,8 +62,32 @@ parse_proton() {
   if [ -n "$_v" ]; then P_MTU="$_v"; fi
 }

-# WARP has no WG profile: its endpoint is unreachable from this host
-# (ADR-007), so via-warp is the local SOCKS5 MASQUE adapter below.
+# Parse WARP MASQUE credentials from root-owned /etc/usque/config.json.
+# Strips PEM headers from endpoint_pub_key/private_key to raw base64 DER
+# required by Mihomo's native type: masque outbound (ADR-010).
+parse_warp_masque() {
+  [ -r "$USQUE_CONF" ] || return 0
+  local _out
+  _out="$(USQUE_CONF="$USQUE_CONF" python3 - <<'PY'
+import json, os, shlex
+with open(os.environ["USQUE_CONF"]) as f:
+    c = json.load(f)
+def strip_pem(v):
+    return "".join(ln.strip() for ln in (v or "").strip().splitlines() if not ln.strip().startswith("-----"))
+vals = {
+    "W_PRIV": strip_pem(c.get("private_key", "")),
+    "W_PUB": strip_pem(c.get("endpoint_pub_key", "")),
+    "W_IP4": (c.get("ipv4") or "").strip(),
+    "W_IP6": (c.get("ipv6") or "").strip(),
+    "W_SERVER": (c.get("endpoint_v4") or "").strip(),
+}
+for k, v in vals.items():
+    if v:
+        print(f"{k}={shlex.quote(v)}")
+PY
+)"
+  eval "$_out"
+}

 for ifc in "$PHYS_IFACE" "$TS_IFACE"; do
   ip link show dev "$ifc" >/dev/null 2>&1 || { echo "ERROR: interface not found: $ifc" >&2; exit 1; }
@@ -96,11 +128,11 @@ emit_config() {
   if [ -n "$STAGING_UID" ]; then
     staging_tun_line="  include-uid: [$STAGING_UID]"
   fi
-  # Adapter/daemon UIDs whose own upstream dials must never be captured:
-  # usque (WARP MASQUE) and cloudflared (QUIC to edge). See ADR-007/008.
+  # Daemon UIDs whose own upstream dials must never be captured:
+  # cloudflared (QUIC to edge). See ADR-008/010.
   local exclude_uid_line=""
   _exclude_uids=""
-  for _u in usque cloudflared; do
+  for _u in cloudflared; do
     _uid="$(id -u "$_u" 2>/dev/null || true)"
     if [ -n "$_uid" ]; then
       if [ -z "$_exclude_uids" ]; then
@@ -115,10 +147,15 @@ emit_config() {
   fi
   local include_tun_line="  include-interface: [lo, $TS_IFACE$DOCKER_IFACE_SUFFIX]"
   parse_proton
+  parse_warp_masque
   if [ "$DRY_RUN" != "1" ] && [ "$P_PRIV" = "$DUMMY_KEY" ]; then
     echo "ERROR: Proton private key not readable from $PROTON_CONF (real render requires it; dummy fallback is preview-only)" >&2
     exit 1
   fi
+  if [ "$DRY_RUN" != "1" ] && { [ "$W_PRIV" = "$DUMMY_KEY" ] || [ "$W_PUB" = "$DUMMY_KEY" ]; }; then
+    echo "ERROR: WARP MASQUE keys not readable from $USQUE_CONF (real render requires them; dummy fallback is preview-only)" >&2
+    exit 1
+  fi
 cat <<YAML_EOF
 # Generated by render-mihomo-config.sh — full-switch (secrets only in root-owned real render; DRY_RUN masked).
 mode: rule
@@ -206,10 +243,17 @@ proxies:
         public-key: $P_PUB
         allowed-ips: ['0.0.0.0/0', '::/0']
   - name: via-warp
-    type: socks5
-    server: 127.0.0.1
-    port: 40000
+    type: masque
+    interface-name: $PHYS_IFACE
+    server: $W_SERVER
+    port: $W_PORT
+    private-key: $W_PRIV
+    public-key: $W_PUB
+    ip: $W_IP4
+    ipv6: $W_IP6
+    mtu: $W_MTU
     udp: true
+    ip-version: dual
   - {name: via-physical, type: direct, interface-name: $PHYS_IFACE}
   - {name: via-tailscale, type: direct, interface-name: $TS_IFACE}

diff --git a/mihomo/usque-warp-socks.service b/mihomo/usque-warp-socks.service
deleted file mode 100644
index 44ede7d..0000000
--- a/mihomo/usque-warp-socks.service
+++ /dev/null
@@ -1,17 +0,0 @@
-[Unit]
-Description=WARP egress adapter (usque MASQUE -> local SOCKS5)
-After=network-online.target
-Wants=network-online.target
-
-[Service]
-Type=simple
-User=usque
-Group=usque
-WorkingDirectory=/etc/usque
-ExecStart=/usr/local/bin/usque socks -b 127.0.0.1 -p 40000 -l --system-dns
-Restart=always
-RestartSec=3s
-LimitNOFILE=1048576
-
-[Install]
-WantedBy=multi-user.target
diff --git a/ts-relay/DECISIONS.md b/ts-relay/DECISIONS.md
index a5abb61..5eeb3b4 100644
--- a/ts-relay/DECISIONS.md
+++ b/ts-relay/DECISIONS.md
@@ -13,3 +13,16 @@
 - **Decision:** Strict split: `ts-relay/ts-relay-net.sh` owns ONLY port 443 (mark `0x1` / table 100); `usque/ssh-link.sh` owns ONLY port 22 (mark `0x2` / table 101). `install.sh` deletes the legacy multiport (22,443) rule on deploy. Table/mark numbers intentionally differ to avoid cross-slice coupling.
 - **Consequences:** Each slice deploys and rolls back independently; deploy order is ssh-link first (port 22 never uncovered), then ts-relay reinstall.
 - **Rollback:** Re-add the multiport rule is NOT the rollback; rollback is `systemctl disable --now ts-sni-relay` (relay) and `systemctl disable --now usque-ssh-link` + delete rule 1001/table 101 (SSH), each independent.
+
+## [2026-12-12] ADR-003: Hardened unprivileged dual-stack SNI relay and Xray cleanup
+
+> Note: supersedes ADR-002 (retires `ts-relay-net.sh` and fwmark/table 100).
+
+- **Context:** Mihomo now owns `:22` and `:443` reply-path routing via `SRC-PORT` rules, making `ts-relay-net.sh` (fwmark `0x1` / table 100) obsolete. The legacy Xray Hysteria2 server config (`server/config.json`, `server/xray.service`) and `clients/mihomo-client.yaml` were unused, and `ts-sni-relay.py` ran as root without connection caps, strict RFC label validation, or dual-stack IPv6 support.
+- **Decision:**
+  - Delete `server/config.json`, `server/xray.service`, `clients/mihomo-client.yaml`, and `ts-relay-net.sh`.
+  - Harden `ts-sni-relay.py`: dual-stack `[::]:443` (`socket.create_server` with `dualstack_ipv6=True`), strict RFC `*.tailscale.com` regex, `MAX_CONNS=256`, handshake/upstream/idle timeouts, and live DNS resolution permitting Mihomo fake-IP ranges while rejecting loopback/unspecified/multicast.
+  - Run `ts-sni-relay.service` as unprivileged `ts-relay` user with `CAP_NET_BIND_SERVICE`, `NoNewPrivileges=true`, `ProtectSystem=strict`, `ProtectHome=true`, `PrivateTmp=true`.
+  - Fix `clients/mihomo-tailscale.yaml` to exclude `192.200.0.0/24` and resolve `+.tailscale.com` via direct Iranian UDP DNS (`178.22.122.100`, `185.51.200.2`) to prevent `ts://tailscale` bootstrap deadlocks.
+- **Consequences:** Single-slice Tailscale SNI relay with least-privilege isolation and zero unused Xray artifacts.
+- **Rollback:** `sudo systemctl disable --now ts-sni-relay.service`.
diff --git a/ts-relay/README.md b/ts-relay/README.md
index 7b9de1b..a288249 100644
--- a/ts-relay/README.md
+++ b/ts-relay/README.md
@@ -1,30 +1,25 @@
 # Slice: ts-relay

-TLS SNI relay for `*.tailscale.com` plus Mihomo (phone-side) and Xray (server-side) configs.
+TLS SNI relay for `*.tailscale.com` plus the phone-side Tailscale Mihomo client config.

 ## Duties

-- `ts-sni-relay.py` + `ts-relay-net.sh` + `ts-sni-relay.service` + `install.sh`: SNI relay on forwarder port 443 (no TLS termination, `*.tailscale.com` only, reply-path via table 100 / mark `0x1`).
-- `clients/`: phone-side Mihomo configs (`mihomo-client.yaml` Hysteria2, `mihomo-tailscale.yaml` Tailscale exit-node).
-- `server/`: Xray Hysteria2 server config + systemd unit.
-- `SETUP.md`: full server/client setup with this layout's paths.
+- `ts-sni-relay.py` + `ts-sni-relay.service` + `install.sh`: hardened dual-stack SNI relay on `:443` running as unprivileged user `ts-relay` (`CAP_NET_BIND_SERVICE`, no TLS termination, strict `*.tailscale.com` validation; reply-path routing owned by Mihomo `SRC-PORT,443,via-physical`, ADR-003).
+- `clients/mihomo-tailscale.yaml`: phone-side Mihomo config routing foreign traffic via the Tailscale exit-node and bypassing Iranian traffic directly.
+- `SETUP.md`: reproducible setup guide for the relay, phone hosts (`bindhosts`), and client config.

 ## Files

-- `ts-sni-relay.py` — the relay (Python stdlib only).
-- `ts-relay-net.sh` — firewall + reply-path routing (idempotent; port 443 only).
-- `ts-sni-relay.service` — systemd unit (runs net.sh in `ExecStartPre`).
-- `install.sh` — install: copy files + net.sh + enable/start + self-test (drops legacy multiport rule).
-- `clients/mihomo-client.yaml` — Hysteria2 client (Hy2 password is `CHANGEME_HY2_PASSWORD` placeholder).
+- `ts-sni-relay.py` — dual-stack SNI relay (Python stdlib only, connection cap 256, timeouts).
+- `ts-sni-relay.service` — hardened systemd unit (`User=ts-relay`, `ProtectSystem=strict`, `CAP_NET_BIND_SERVICE`).
+- `install.sh` — root install: creates `ts-relay` user, removes retired `/usr/local/bin/ts-relay-net.sh`, installs unit + script, allows `443/tcp`, runs allow/drop self-tests.
 - `clients/mihomo-tailscale.yaml` — Tailscale client (`auth-key` placeholder; state dir never in repo).
 - `clients/ruleset/.gitkeep` — rule-provider cache dir (downloaded at runtime, never committed).
-- `server/config.json` — Xray Hysteria2 server (auth is `CHANGEME_HY2_PASSWORD` placeholder).
-- `server/xray.service` — Xray systemd unit.
 - `SETUP.md` — setup guide (this layout).
-- `DECISIONS.md` — ADR-001 import, ADR-002 scope split 22/443.
+- `DECISIONS.md` — ADR-001 import, ADR-002 scope split, ADR-003 unprivileged relay hardening & Xray cleanup.

 ## Key Risks & Invariants

-- SSH (:22) is NOT handled here — it lives in `../usque/ssh-link.sh` (table 101 / mark `0x2`); no cross-coupling by design.
-- Secrets stay placeholders in repo: Hy2 password `CHANGEME_HY2_PASSWORD`, Tailscale `auth-key` placeholder; tailscale `*.state` / `profile-data/` / `key.pem` never enter the repo.
-- Live relay state (root-owned, not in repo): `/usr/local/bin/ts-sni-relay.py`, `/usr/local/bin/ts-relay-net.sh`, `/etc/systemd/system/ts-sni-relay.service`.
+- Reply-path routing for `:443` is owned by Mihomo (`SRC-PORT,443,via-physical` after `100.64.0.0/10,via-tailscale`), never iptables fwmarks (ADR-003).
+- Secrets stay placeholders in repo: Tailscale `auth-key` placeholder (`tskey-auth-xxxx`); tailscale `*.state` / `profile-data/` / `key.pem` never enter the repo.
+- Live relay state (root-owned, not in repo): `/usr/local/bin/ts-sni-relay.py`, `/etc/systemd/system/ts-sni-relay.service`.
diff --git a/ts-relay/SETUP.md b/ts-relay/SETUP.md
index 64645a3..9bb9f79 100644
--- a/ts-relay/SETUP.md
+++ b/ts-relay/SETUP.md
@@ -1,293 +1,58 @@
-# Xray Hysteria2 Server + Mihomo Client Setup (OPTIMIZED for Iran)
+# Tailscale SNI Relay + Mihomo Client Setup (Iran-Optimized)

-> Layout in this repo: relay lives at `ts-relay/` root, phone configs in
-> `ts-relay/clients/`, Xray files in `ts-relay/server/`.
-> SSH (:22) is intentionally NOT covered here — see `../usque/ssh-link.sh`
-> (mark `0x2`/table 101, ADR-003). This slice covers ONLY: control-plane
-> relay + mihomo + xray.
+> Layout in this repo: relay lives at `ts-relay/` root (`ts-sni-relay.py`, `ts-sni-relay.service`, `install.sh`), phone config in `ts-relay/clients/mihomo-tailscale.yaml`.
 >
-> Secrets are placeholders in this repo: Hy2 password is
-> `CHANGEME_HY2_PASSWORD` (both `server/config.json` and
-> `clients/mihomo-client.yaml`); Tailscale `auth-key` is `tskey-auth-xxxx`.
-> Put real values only on the target machine, never in chat or commits.
+> Secrets stay placeholders in this repo: Tailscale `auth-key` is `tskey-auth-xxxx`. Put real values only on the client device, never in chat or commits.
 >
-> Forwarder clean IP: `194.76.154.73` (public, safe). tsnet uses the PHONE's
-> OS resolver (`/system/etc/hosts`), not the `hosts:` block in
-> `mihomo-tailscale.yaml` — update BOTH the phone hosts file and the
-> `hosts:` block if the forwarder IP ever changes.
+> Forwarder clean IP: `194.76.154.73` (public, safe). `tsnet` inside Mihomo uses the phone's OS resolver (`/system/etc/hosts`), not the `hosts:` block in `mihomo-tailscale.yaml` — update BOTH the phone hosts file and the `hosts:` block if the forwarder IP ever changes.
 >
-> IPv6: enabled in `mihomo-tailscale.yaml` only (`ipv6:true`,
-> `dns.ipv6:true`, `fake-ip-range6`, TUN `inet6-address` + `::/0` route) —
-> Tailscale/exit-node carry v6 end-to-end. `mihomo-client.yaml` (Hysteria2)
-> stays `ipv6:false` (upstream SOCKS5 has no IPv6).
-> If the client machine itself has no IPv6 on any interface (common on
-> v4-only LANs and carriers), Mihomo disables the TUN v6 address at
-> startup — the log shows `Meta([198.18.0.0/30],[])` and AAAA queries
-> return NODATA. Force it on (exit node supplies real v6 upstream):
-> `sudo SKIP_SYSTEM_IPV6_CHECK=1 ./mihomo -f mihomo-tailscale.yaml`.
+> IPv6: enabled in `mihomo-tailscale.yaml` (`ipv6: true`, `dns.ipv6: true`, `fake-ip-range6`, TUN `inet6-address` + `::/0` route) because the Tailscale exit node carries v4+v6 end-to-end. On v4-only LANs/carriers, Mihomo disables the TUN v6 address at startup (`Meta([198.18.0.0/30],[])`) unless forced on:
+> `sudo SKIP_SYSTEM_IPV6_CHECK=1 ./mihomo -f mihomo-tailscale.yaml`
 > Healthy log line: `Meta([198.18.0.0/30],[fdfe:dcba:9876::1])`.

-This document describes: an Xray server (Hysteria2/QUIC UDP) forwarding all traffic
-to an upstream SOCKS5, and two Mihomo (Clash Meta) client configs in full TUN mode.
-
-## Workspace files
+## Workspace Files

 | File | Purpose |
 |---|---|
-| `server/config.json` | Xray server configuration (password placeholder) |
-| `server/xray.service` | systemd unit for Xray |
-| `clients/mihomo-client.yaml` | Mihomo client - Hysteria2 outbound - OPTIMIZED for Iran |
-| `clients/mihomo-tailscale.yaml` | Mihomo client - Tailscale outbound - same base, foreign via Tailscale exit-node |
+| `ts-sni-relay.py` | Dual-stack TLS SNI relay for `*.tailscale.com` (Python stdlib only) |
+| `ts-sni-relay.service` | Hardened systemd unit (`User=ts-relay`, `CAP_NET_BIND_SERVICE`) |
+| `install.sh` | Root install: creates `ts-relay` user, installs unit + script, allows `443/tcp`, runs self-tests |
+| `clients/mihomo-tailscale.yaml` | Mihomo client config (foreign traffic via Tailscale exit-node, Iran direct) |
 | `clients/ruleset/` | Runtime rule-provider cache (downloaded, never committed) |
-| `ts-sni-relay.py` | SNI relay (Python stdlib only) |
-| `ts-relay-net.sh` | Firewall + reply-path routing, port 443 only |
-| `ts-sni-relay.service` | Relay systemd unit |
-| `install.sh` | Relay install: copy + net.sh + enable/start + self-test |
-| `SETUP.md` | This doc |
-
-## 1. Server (Xray-core)
-
-### Key decision: QUIC transport
-
-The old Xray `quic` transport was removed in modern Xray-core (see XTLS/Xray-core#3772, #3788).
-The QUIC transport doc page is a stub.
-
-**Chosen replacement:** **Hysteria2** inbound/transport (`protocol: hysteria`, `method: hysteria`) - QUIC/UDP-based.
-
-### Server requirements implemented
+| `SETUP.md` | This guide |

-- Listen: `::` UDP `8443` (Hysteria2 QUIC, dual-stack v4/v6)
-- Credentials: password placeholder (set the real one on the server only)
-- All traffic redirected to upstream SOCKS5: `100.74.8.111:7890`
-- No DNS / no extra resolve on Xray side (`targetStrategy: "AsIs"`, no `dns` block, no sniffing)
-- No logs (`access: none`, `error: none`, `loglevel: none`) - use `warning` + file during bring-up
-- systemd service provided
+## 1. Server Relay (`ts-sni-relay`, forwarder `194.76.154.73`)

-### Server config (`server/config.json`)
+Some Iranian ISPs block port 443 to Tailscale infrastructure (`controlplane.tailscale.com`, `derp*`) regardless of SNI. The relay on a clean VPS IP inspects only the TLS ClientHello SNI, validates `*.tailscale.com` against a strict RFC subdomain pattern, resolves the real backend via live DNS, and pipes TCP bytes without TLS termination.

-Single inbound `in-hysteria2` -> single outbound `proxy-out` (socks).
-No `routing` block: with one outbound it is the default route. Add explicit routing only if you add more outbounds.
-
-### systemd service (`server/xray.service`)
-
-See `server/xray.service` in this slice.
-
-### Xray release used
-
-- **Version:** `v26.11.9`
-- **Direct download:** https://github.com/XTLS/Xray-core/releases/download/v26.11.9/Xray-linux-64.zip
-
-### Server install (Linux amd64)
+Install on the server (as root, from repo root):

 ```bash
-# 1) Install binary
-sudo unzip -o Xray-linux-64.zip -d /usr/local/bin/ xray
-sudo mkdir -p /usr/local/share/xray
-sudo unzip -o Xray-linux-64.zip -d /usr/local/share/xray geoip.dat geosite.dat
-sudo chmod +x /usr/local/bin/xray
-
-# 2) Install config (from this repo's server/ dir) + set the real password on the server only
-sudo mkdir -p /usr/local/etc/xray
-sudo cp server/config.json /usr/local/etc/xray/config.json
-sudo sed -i 's/CHANGEME_HY2_PASSWORD/<real-hy2-password>/' /usr/local/etc/xray/config.json
-
-# 3) Generate self-signed TLS cert (required by QUIC/Hysteria2)
-# NOTE: must include SAN, modern TLS ignores bare CN:
-sudo openssl req -x509 -nodes -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
-  -days 3650 -keyout /usr/local/etc/xray/key.pem -out /usr/local/etc/xray/cert.pem \
-  -subj "/CN=xray.local" -addext "subjectAltName=DNS:xray.local"
-
-# Optional: pin fingerprint in Mihomo client instead of skip-cert-verify:
-# openssl x509 -noout -fingerprint -sha256 -inform pem -in /usr/local/etc/xray/cert.pem
-
-# 4) Install and start service
-sudo cp server/xray.service /etc/systemd/system/xray.service
-sudo systemctl daemon-reload
-sudo systemctl enable --now xray
-sudo systemctl status xray --no-pager
-
-# 5) Firewall
-sudo ufw allow 8443/udp
+sudo bash ts-relay/install.sh
 ```

-## 2. Relay (ts-sni-relay, forwarder 194.76.154.73)
-
-Some Iranian ISPs block the whole port-443 path to Tailscale infrastructure
-(`controlplane.tailscale.com` in `192.200.0.0/24`, `derp*`) regardless of SNI.
-DNS resolves fine but TCP never completes. The relay on a clean IP reads only
-the ClientHello SNI, forwards `*.tailscale.com` to the real backend (resolved
-live), and pipes bytes without TLS termination.
+Reply-path routing for `:443` is owned by Mihomo (`SRC-PORT,443,via-physical` after `100.64.0.0/10,via-tailscale`), so Tailscale-peer replies stay on `tailscale0` while public `:443` replies exit `ens3` (ADR-003).

-Install (on the server, as root) — from this slice root:
+Manual self-test:

 ```bash
-sudo ./install.sh
-# self-test inside install.sh: local /key must return mkey
 curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 \
   'https://controlplane.tailscale.com:443/key?v=130'   # must return mkey
+curl -m 5 -sk --resolve example.com:443:127.0.0.1 \
+  'https://example.com:443/'                           # must fail (disallowed SNI)
 ```

-Routing note: if the server default route points into a tunnel, replies to
-inbound :443 use table 100 / mark `0x1` via the physical gateway
-(`ts-relay-net.sh`, idempotent). Port 22 is NOT handled here.
-
-Phone side: the engine talking to control-plane/DERP is tsnet inside Mihomo,
-which uses the phone OS DNS — so the phone needs `/system/etc/hosts` entries
-(root) pointing controlplane/login/derp1-3 at the forwarder IP. The `hosts:`
-block in `mihomo-tailscale.yaml` only affects app DNS, kept in sync anyway.
-After changing hosts, wipe stale tsnet state and log in fresh.
-Editing `/system/etc/hosts` directly never works (read-only original); use a
-systemless-hosts module that bind-mounts its own file over it — current pick
-is [bindhosts](https://github.com/bindhosts/bindhosts) (APatch/KernelSU/Magisk,
-WebUI for custom rules). Add ONLY the five forwarder lines as custom rules and
-skip its adblock sources. If default sources get enabled by accident (tens of
-thousands of blocked entries), recover with `su -c bindhosts --force-reset`
-(or the manager action button), then re-add the custom rules and verify with
-`tail /system/etc/hosts`.
-
-## 3. Client (Mihomo) - OPTIMIZED for Iran
-
-Both `clients/mihomo-client.yaml` (Hysteria2) and `clients/mihomo-tailscale.yaml`
-(Tailscale) share the same base. Only `proxies / proxy-groups / dns ts:// policy /
-TUN route-exclude` differ.
-
-### Client requirements implemented
-
-- Mihomo full TUN, redirect everything through proxy
-- Remote server (Hy2): `193.151.143.210:8443`
-- Hysteria2 proxy with password (Hy2 config) / Tailscale node with exit-node (Tailscale config)
-- Bypass LAN/private
-- Bypass Iran domains and IPs (geo)
-- Block ads locally
-- Iranian UDP DNS only (no DoH/DoT/DoQ - they do not work reliably from Iran)
-
-### Iran DNS optimization (both configs)
-
-- `ipv6: false` globally + `dns.ipv6: false` in Hy2 config - no AAAA leaks, no AAAA delay
-  (Tailscale config enables both - exit-node carries v6 end-to-end)
-- `enhanced-mode: fake-ip` + `respect-rules: true`:
-  - PROXY/foreign domains -> instant fake-ip, domain sent to proxy for remote resolution. No local foreign DNS query = no leak + fastest.
-  - DIRECT/Iranian domains -> real IP via `direct-nameserver` (Iranian UDP).
-- `cache-algorithm: arc` + `profile.store-fake-ip: true` - adaptive cache + persist across restarts
-- `use-system-hosts: false`, `use-hosts: true` - never fall back to system DNS (hijack/leak risk in Iran)
-- `default-nameserver / proxy-server-nameserver / direct-nameserver / nameserver`:
-  - `178.22.122.100`, `185.51.200.2` (Iranian UDP)
-- `nameserver-policy: "rule-set:ir"` -> Iranian UDP
-- `direct-nameserver-follow-policy: false` - explicit, no loop
-- No `fallback:` block - in fake-ip mode foreign domains never hit `nameserver`, so no fallback leak path
-- `tun.dns-hijack: [any:53, tcp://any:53]` - hijack all port-53, prevents app bypass / ISP hijack
-- `tun.route-exclude-address`: DNS IPs (+ Hy2 server IP in Hy2 config) bypass TUN - anti-loop, direct UDP 53
-- `sniffer.override-destination: true` for HTTP/TLS/QUIC - IP connections re-routed by sniffed domain, needed for `ircidr no-resolve` to work correctly
-- `fake-ip-filter` (blacklist): `*.lan *.local *.arpa time.* ntp.*` (+ `*.ts.net *.tailscale.com` in Tailscale config) get real IP
-
-### TUN (both configs)
-
-- `stack: mixed`, `auto-route`, `auto-detect-interface`, `strict-route`, `mtu: 9000`, `udp-timeout: 300`
-- `route-address: [0.0.0.0/1, 128.0.0.0/1]` - full IPv4 via TUN
-  (Tailscale config adds `::/0` + `inet6-address` for full IPv6 via TUN)
-- Hy2 config excludes `193.151.143.210/32` + DNS IPs from TUN (anti-loop)
-- Tailscale config excludes DNS IPs + `192.200.0.0/24` + forwarder IP from TUN
-
-### Rules (both configs)
-
-```yaml
-rules:
-  - IP-CIDR,178.22.122.100/32,DIRECT,no-resolve
-  - IP-CIDR,185.51.200.2/32,DIRECT,no-resolve
-  - IP-CIDR,78.157.42.100/32,DIRECT,no-resolve
-  - IP-CIDR,78.157.42.101/32,DIRECT,no-resolve
-  - RULE-SET,private,DIRECT,no-resolve   # bypass LAN/private
-  - RULE-SET,category-ads-all,REJECT     # block ads
-  - RULE-SET,ir,DIRECT                   # bypass Iran domains/geo
-  - RULE-SET,ircidr,DIRECT,no-resolve    # bypass Iran IPs if IP already available (no DNS lookup)
-  - MATCH,PROXY                          # Hy2: via xray-hy2 / Tailscale: via tailscale exit-node
-```
-
-Rule providers from Chocolate4U/Iran-clash-rules:
-`private` (ipcidr) -> DIRECT, `ir` (domain) -> DIRECT,
-`ircidr` (ipcidr) -> DIRECT, `category-ads-all` (domain) -> REJECT.
-
-### Config A - Hysteria2 (`clients/mihomo-client.yaml`)
-
-Set the real password locally (never commit it):
-
-```bash
-mkdir -p ~/.config/mihomo
-sed 's/CHANGEME_HY2_PASSWORD/<real-hy2-password>/' clients/mihomo-client.yaml > ~/.config/mihomo/config.yaml
-sudo mihomo -d ~/.config/mihomo
-```
-
-- **Proxy:** `hysteria2` to `193.151.143.210:8443`, `sni: xray.local`, `skip-cert-verify: true`, `alpn: [h3]`
-- For better security, replace `skip-cert-verify: true` with `fingerprint:` (see server install step).
-- `PROXY` group: `xray-hy2, DIRECT`
-
-### Config B - Tailscale (`clients/mihomo-tailscale.yaml`)
-
-Same base, but outbound is native Tailscale (`tsnet`, no `tailscaled` needed).
-Foreign traffic goes via Tailscale exit-node, Iranian traffic bypasses.
-
-```bash
-# 1) Put your auth key in a local copy (never in the repo)
-sed 's/tskey-auth-xxxx/<real-auth-key>/' clients/mihomo-tailscale.yaml > ~/.config/mihomo/config.yaml
-# 2) Run
-mkdir -p ~/.config/mihomo
-sudo mihomo -d ~/.config/mihomo
-# 3) First connection to tailscale node may timeout while tsnet logs in - retry once.
-```
-
-- You MUST have an exit-node outside Iran in your tailnet, otherwise public internet via Tailscale fails by design (only `100.64.0.0/10` works).
-- To pin: `exit-node: 100.x.y.z` or hostname instead of `auto:any`.
-- For Headscale: uncomment `control-url: https://headscale.example.com`.
-- If `controlplane.tailscale.com` is blocked, set `dialer-proxy:` to a working outbound name.
-- Get auth key: https://login.tailscale.com/admin/settings/keys (reusable or ephemeral).
-- First run without `auth-key` prints interactive login URL in logs.
-- DNS extras vs Hy2 config:
-  - `nameserver-policy: "+.ts.net / +.tailscale.com" -> ts://tailscale` (MagicDNS via Tailscale)
-  - `fake-ip-filter += *.ts.net, *.tailscale.com` (must get real 100.x, never fake-ip)
-- `state-dir: ./tailscale` stores tsnet state. Use an absolute path (e.g. `/var/lib/mihomo/tailscale`) on Linux; never commit it.
-
-### Verify config
-
-```bash
-mkdir -p /tmp/mihomo-test
-/usr/bin/mihomo -t -d /tmp/mihomo-test -f clients/mihomo-client.yaml
-/usr/bin/mihomo -t -d /tmp/mihomo-test -f clients/mihomo-tailscale.yaml
-```
-
-Smoke-test checklist:
-
-- [x] YAML parses, required top-level keys present
-- [x] No DoH/DoT/DoQ in any `*-nameserver` (UDP-only for Iran)
-- [x] `fake-ip + respect-rules + dns-hijack` present (no leak, fast)
-- [x] `route-exclude` for DNS (+ Hy2 server) present (anti-loop)
-- [x] Tailscale: `exit-node: auto:any`, `udp: true`, `accept-routes: true`, `ts://` policy + fake-ip bypass for `*.ts.net`
-- [x] Rules order: private -> ads REJECT -> ir/ircidr DIRECT -> MATCH
-- [x] No live secrets in repo (placeholders only)
+## 2. Phone Hosts (`bindhosts`)

-## 4. Notes / caveats
+Because `tsnet` inside Mihomo uses the phone's OS DNS (`/system/etc/hosts`), point `controlplane.tailscale.com`, `login.tailscale.com`, and `derp1.tailscale.com`..`derp3.tailscale.com` at the forwarder IP (`194.76.154.73`).

-- **QUIC/Hysteria2 TLS:** server requires cert/key. Self-signed must include SAN (`DNS:xray.local`). Client currently uses `skip-cert-verify: true`.
-- **Upstream SOCKS5:** Xray forwards as-is to `100.74.8.111:7890`. End-to-end UDP and IPv6 support depend on that upstream.
-- **No DNS/resolve on server:** intentional (`targetStrategy: "AsIs"`, no dns block).
-- **Iran UDP-only:** DoH/DoT/DoQ are intentionally NOT used. All `*-nameserver` are bare UDP IPs.
-- **`nameserver-policy` rule-set:** must be domain-compatible. `private` is ipcidr, so it cannot be used in `nameserver-policy` (only `ir` domain set is used there).
-- **Firewall:** open UDP `8443` on server v4/v6. Tailscale config needs no inbound port.
-- **Secrets:** placeholders in repo (`CHANGEME_HY2_PASSWORD`, `tskey-auth-xxxx`). Set real values only on target machines. Rotate if shared.
+- Use [bindhosts](https://github.com/bindhosts/bindhosts) (APatch/KernelSU/Magisk) with custom rules only and skip its adblock sources.
+- If default adblock sources are enabled by accident, recover with `su -c bindhosts --force-reset`, re-add the five forwarder lines, and verify with `tail /system/etc/hosts`.
+- After changing hosts, wipe stale `tsnet` state and log in fresh.

-## 5. References
+## 3. Client (`clients/mihomo-tailscale.yaml`)

-- Xray docs: https://xtls.github.io/en/config/
-- Hysteria inbound: https://xtls.github.io/en/config/inbounds/hysteria.html
-- Hysteria transport: https://xtls.github.io/en/config/transports/hysteria.html
-- Xray transport/streamSettings: https://xtls.github.io/en/config/transport.html
-- Xray socks outbound: https://xtls.github.io/en/config/outbounds/socks.html
-- Xray log: https://xtls.github.io/en/config/log.html
-- Xray Hysteria2 example: https://github.com/XTLS/Xray-examples/blob/main/Hysteria2/server.jsonc
-- Mihomo docs: https://wiki.metacubex.one/en/config/
-- Mihomo Hysteria2 proxy: https://wiki.metacubex.one/en/config/proxies/hysteria2/
-- Mihomo Tailscale proxy: https://wiki.metacubex.one/en/config/proxies/tailscale/
-- Mihomo TUN: https://wiki.metacubex.one/en/config/inbound/tun/
-- Mihomo DNS: https://wiki.metacubex.one/en/config/dns/
-- Mihomo rule-providers: https://wiki.metacubex.one/en/config/rule-providers/
-- Iran clash rules: https://github.com/Chocolate4U/Iran-clash-rules
-- Tailscale auth keys: https://tailscale.com/kb/1085/auth-keys
+- **TUN + IPv6:** `stack: mixed`, `auto-route: true`, `strict-route: true`, `mtu: 9000`, `route-address: [0.0.0.0/1, 128.0.0.0/1, ::/0]`.
+- **Exclusions (`route-exclude-address`):** Iranian DNS IPs, `192.200.0.0/24` (Tailscale control-plane), and `194.76.154.73/32` (SNI forwarder).
+- **Iran DNS optimization:** `enhanced-mode: fake-ip`, `respect-rules: true`, `use-system-hosts: false`, Iranian UDP DNS (`178.22.122.100`, `185.51.200.2`) for `default-nameserver`, `direct-nameserver`, `nameserver`, `rule-set:ir`, and `+.tailscale.com` (prevents `ts://tailscale` bootstrap deadlock), while `+.ts.net` uses `ts://tailscale`.
+- **Rules:** Iranian DNS direct -> `private` direct -> `category-ads-all` reject -> `ir` / `ircidr` direct -> `MATCH,tailscale`.
diff --git a/ts-relay/clients/mihomo-client.yaml b/ts-relay/clients/mihomo-client.yaml
deleted file mode 100644
index 2e9f3e5..0000000
--- a/ts-relay/clients/mihomo-client.yaml
+++ /dev/null
@@ -1,163 +0,0 @@
-# Mihomo (Clash Meta) client - OPTIMIZED for Iran / UDP-only DNS
-# Server: Xray Hysteria2 (QUIC/UDP) at 193.151.143.210:8443
-# Full TUN: redirects everything through the proxy.
-# DNS strategy: fake-ip (instant) + respect-rules, ALL DNS over plain UDP
-# (DoH/DoT/DoQ do not work reliably from Iran - do NOT switch to tls/https).
-# Foreign/proxied domains: NO local DNS lookup, fake-ip returns instantly,
-# domain is sent to proxy for remote resolution (no leak, fastest).
-# Iranian/direct domains: resolved via Iranian UDP DNS.
-
-mixed-port: 7890
-allow-lan: false
-mode: rule
-log-level: info
-ipv6: false            # upstream SOCKS5 currently has no IPv6; enable when upstream supports it
-external-controller: 127.0.0.1:9090
-unified-delay: true
-tcp-concurrent: true
-find-process-mode: strict
-
-profile:
-  store-selected: true
-  store-fake-ip: true  # persist fake-ip mapping across restarts = faster
-
-sniffer:
-  enable: true
-  sniff:
-    HTTP:
-      ports: [80, 8080-8880]
-      override-destination: true
-    TLS:
-      ports: [443, 8443]
-      override-destination: true
-    QUIC:
-      ports: [443, 8443]
-      override-destination: true
-
-tun:
-  enable: true
-  stack: mixed            # TCP system, UDP gvisor. Alternatives: system/gvisor/mips (mips = Mihomo IP stack, default)
-  auto-route: true
-  auto-detect-interface: true
-  dns-hijack:
-    - any:53              # hijack all port-53 to prevent leak / ISP hijack
-    - tcp://any:53
-  strict-route: true
-  mtu: 9000
-  udp-timeout: 300
-  # IPv6 disabled until upstream SOCKS5 supports IPv6
-  # inet6-address:
-  #   - fdfe:dcba:9876::1/126
-  route-address:
-    - 0.0.0.0/1
-    - 128.0.0.0/1
-  route-exclude-address:
-    - 193.151.143.210/32  # Hy2 server - must not re-enter TUN (anti-loop)
-    - 178.22.122.100/32   # Iranian DNS - direct, no TUN
-    - 185.51.200.2/32
-    - 78.157.42.100/32
-    - 78.157.42.101/32
-  # endpoint-independent-nat: false
-
-dns:
-  enable: true
-  ipv6: false
-  cache-algorithm: arc   # ARC > LRU for mixed IR/foreign workload
-  prefer-h3: false        # Iran: keep false, all DNS is plain UDP
-  use-hosts: true
-  use-system-hosts: false # do NOT fall back to system DNS (leak/hijack risk in Iran)
-  listen: 0.0.0.0:1053
-  enhanced-mode: fake-ip
-  fake-ip-range: 198.18.0.0/16
-  fake-ip-filter-mode: blacklist
-  fake-ip-filter:
-    - '*.lan'
-    - '*.local'
-    - '*.arpa'            # reverse DNS - real IP
-    - 'localhost.ptlogin2.qq.com'
-    - 'time.*'            # NTP - real IP for direct connect
-    - 'ntp.*'
-  respect-rules: true     # DIRECT rules get real IP, PROXY rules get fake-ip (no leak)
-  default-nameserver:     # used to resolve DNS server hostnames - must be UDP IP, never DoH
-    - 178.22.122.100
-    - 185.51.200.2
-  proxy-server-nameserver: # used to resolve proxy server hostname (here IP, unused but kept UDP)
-    - 178.22.122.100
-    - 185.51.200.2
-  direct-nameserver:      # Iranian/direct domains - UDP only
-    - 178.22.122.100
-    - 185.51.200.2
-  direct-nameserver-follow-policy: false
-  nameserver-policy:
-    "rule-set:ir":
-      - 178.22.122.100
-      - 185.51.200.2
-  nameserver:             # fallback - UDP only. Foreign domains in fake-ip mode never hit this (no leak).
-    - 178.22.122.100
-    - 185.51.200.2
-
-proxies:
-  - name: "xray-hy2"
-    type: hysteria2
-    server: 193.151.143.210
-    port: 8443
-    password: "CHANGEME_HY2_PASSWORD"
-    sni: xray.local
-    skip-cert-verify: true  # self-signed; pin fingerprint when possible (see SETUP.md)
-    # fingerprint: "SHA256:..."  # openssl x509 -noout -fingerprint -sha256 -inform pem -in cert.pem
-    alpn:
-      - h3
-    # up: "100 Mbps"      # optional, match server brutal if needed
-    # down: "100 Mbps"
-
-proxy-groups:
-  - name: "PROXY"
-    type: select
-    proxies:
-      - xray-hy2
-      - DIRECT
-
-rule-providers:
-  private:
-    type: http
-    format: text
-    behavior: ipcidr
-    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/private.txt"
-    path: ./ruleset/private.txt
-    interval: 86400
-    proxy: DIRECT
-  ir:
-    type: http
-    format: text
-    behavior: domain
-    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/ir.txt"
-    path: ./ruleset/ir.txt
-    interval: 86400
-    proxy: DIRECT
-  ircidr:
-    type: http
-    format: text
-    behavior: ipcidr
-    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/ircidr.txt"
-    path: ./ruleset/ircidr.txt
-    interval: 86400
-    proxy: DIRECT
-  category-ads-all:
-    type: http
-    format: text
-    behavior: domain
-    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/category-ads-all.txt"
-    path: ./ruleset/category-ads-all.txt
-    interval: 86400
-    proxy: DIRECT
-
-rules:
-  - IP-CIDR,178.22.122.100/32,DIRECT,no-resolve
-  - IP-CIDR,185.51.200.2/32,DIRECT,no-resolve
-  - IP-CIDR,78.157.42.100/32,DIRECT,no-resolve
-  - IP-CIDR,78.157.42.101/32,DIRECT,no-resolve
-  - RULE-SET,private,DIRECT,no-resolve   # bypass LAN/private
-  - RULE-SET,category-ads-all,REJECT     # block ads
-  - RULE-SET,ir,DIRECT                   # bypass Iran domains/geo (real IP via Iranian DNS)
-  - RULE-SET,ircidr,DIRECT,no-resolve    # bypass Iran IPs if IP already available (no DNS lookup)
-  - MATCH,PROXY                          # everything else through Hysteria2
diff --git a/ts-relay/clients/mihomo-tailscale.yaml b/ts-relay/clients/mihomo-tailscale.yaml
index e09e2c8..972f16a 100644
--- a/ts-relay/clients/mihomo-tailscale.yaml
+++ b/ts-relay/clients/mihomo-tailscale.yaml
@@ -1,6 +1,5 @@
 # Mihomo client - Tailscale outbound (Iran optimized, UDP-only DNS)
-# Same base as mihomo-client.yaml, but foreign traffic goes via Tailscale exit-node.
-# Iranian traffic bypasses (DIRECT). No Hysteria2 / Xray needed for this config.
+# Foreign traffic goes via Tailscale exit-node; Iranian traffic bypasses (DIRECT).
 # REQUIREMENT: tailnet must have an exit-node OUTSIDE Iran (exit-node: auto:any).
 # Without an exit-node, only 100.64.0.0/10 tailnet IPs work, public internet fails.

@@ -9,7 +8,6 @@ allow-lan: false
 mode: rule
 log-level: info
 # IPv6 ON here: Tailscale + exit-node fully support v6 end-to-end.
-# (mihomo-client.yaml stays ipv6:false — its upstream SOCKS5 has no IPv6.)
 ipv6: true
 external-controller: 127.0.0.1:9090
 unified-delay: true
@@ -66,10 +64,7 @@ tun:
     - 185.51.200.2/32
     - 78.157.42.100/32
     - 78.157.42.101/32
-    - 192.200.0.101/32    # Tailscale control-plane (hosts-pinned) - never via TUN
-    - 192.200.0.102/32
-    - 192.200.0.107/32
-    - 192.200.0.109/32
+    - 192.200.0.0/24      # Tailscale control-plane (hosts-pinned) - never via TUN
     - 194.76.154.73/32    # SNI forwarder (clean IP) - direct, never via TUN/Tailscale

 dns:
@@ -111,7 +106,8 @@ dns:
     "+.ts.net":           # MagicDNS via Tailscale outbound
       - ts://tailscale
     "+.tailscale.com":
-      - ts://tailscale
+      - 178.22.122.100
+      - 185.51.200.2
   nameserver:
     - 178.22.122.100
     - 185.51.200.2
diff --git a/ts-relay/install.sh b/ts-relay/install.sh
index 9d00466..4e8989b 100755
--- a/ts-relay/install.sh
+++ b/ts-relay/install.sh
@@ -1,28 +1,48 @@
 #!/usr/bin/env bash
 # Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
-# install.sh — global install for ts-sni-relay (ONE systemd service total).
-# Run as root:  sudo ./install.sh
-# Env overrides: IFACE (default ens3), GW (auto-detected).
+# Root install for ts-sni-relay (unprivileged systemd service on :443).
+# Reply-path routing for :443 is owned by Mihomo (SRC-PORT,443,via-physical);
+# this script never installs iptables mangle marks or policy tables.
+# Run as root: sudo bash ts-relay/install.sh
 set -euo pipefail
-cd "$(dirname "$0")"
-
-install -m 755 ts-sni-relay.py /usr/local/bin/ts-sni-relay.py
-install -m 755 ts-relay-net.sh  /usr/local/bin/ts-relay-net.sh
-install -m 644 ts-sni-relay.service /etc/systemd/system/ts-sni-relay.service
-
-# Drop the legacy multiport (22,443) rule from the earlier experiment — SSH now
-# lives in ~/vpn (usque/ssh-link.sh, mark 0x2/table 101). Then (re)install the
-# 443-only rule via ts-relay-net.sh.
-iptables -t mangle -D OUTPUT -p tcp -m multiport --sports 22,443 -j MARK --set-mark 0x1 2>/dev/null || true
-/usr/local/bin/ts-relay-net.sh
-sleep 1
+
+[ "$(id -u)" -eq 0 ] || { echo "ERROR: must run as root" >&2; exit 1; }
+
+SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
+
+# Create dedicated unprivileged service user idempotently (CAP_NET_BIND_SERVICE binds :443).
+if ! id -u ts-relay >/dev/null 2>&1; then
+  useradd --system --no-create-home --shell /usr/sbin/nologin ts-relay
+  echo "Created system user: ts-relay"
+fi
+
+# Remove retired net-hook script if present from older installs (ADR-003).
+rm -f /usr/local/bin/ts-relay-net.sh
+
+install -m 0755 "$SCRIPT_DIR/ts-sni-relay.py" /usr/local/bin/ts-sni-relay.py
+install -m 0644 "$SCRIPT_DIR/ts-sni-relay.service" /etc/systemd/system/ts-sni-relay.service
+
+# Ensure inbound 443/tcp is allowed when UFW is installed.
+if command -v ufw >/dev/null 2>&1; then
+  ufw allow 443/tcp >/dev/null || true
+fi
+
 systemctl daemon-reload
-systemctl enable --now ts-sni-relay
+systemctl enable --now ts-sni-relay.service
+systemctl restart ts-sni-relay.service
 sleep 2
-systemctl status ts-sni-relay --no-pager | head -12 || true
-ss -tlnp | grep ':443' || { echo 'NOT LISTENING on 443'; exit 1; }
-echo '--- self-test via relay ---'
+
+systemctl is-active --quiet ts-sni-relay.service || { echo "ERROR: ts-sni-relay.service not active" >&2; exit 1; }
+ss -tln | grep -qE ':443\s' || { echo "ERROR: nothing listening on :443" >&2; exit 1; }
+
+echo "--- self-test via relay (allow controlplane.tailscale.com) ---"
 RELAY_OUT="$(curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 'https://controlplane.tailscale.com:443/key?v=130' || true)"
-echo "$RELAY_OUT" | head -4 || true
-echo "$RELAY_OUT" | grep -q 'mkey' || { echo 'relay self-test: FAIL no mkey via 127.0.0.1:443' >&2; exit 1; }
-echo 'install OK'
+printf '%s\n' "$RELAY_OUT" | grep -q 'mkey' || { echo "ERROR: relay self-test failed (no mkey via 127.0.0.1:443)" >&2; exit 1; }
+
+echo "--- self-test via relay (drop disallowed SNI example.com) ---"
+if curl -m 5 -sk --resolve example.com:443:127.0.0.1 'https://example.com:443/' >/dev/null 2>&1; then
+  echo "ERROR: relay accepted disallowed SNI example.com" >&2
+  exit 1
+fi
+
+echo "install OK (user=$(ps -eo user=,args= | awk '/ts-sni-relay\.py/{print $1; exit}'))"
diff --git a/ts-relay/server/config.json b/ts-relay/server/config.json
deleted file mode 100644
index 054a71c..0000000
--- a/ts-relay/server/config.json
+++ /dev/null
@@ -1,57 +0,0 @@
-{
-  "log": {
-    "access": "none",
-    "error": "none",
-    "loglevel": "none"
-  },
-  "inbounds": [
-    {
-      "tag": "in-hysteria2",
-      "listen": "::",
-      "port": 8443,
-      "protocol": "hysteria",
-      "settings": {
-        "version": 2,
-        "users": [
-          {
-            "auth": "CHANGEME_HY2_PASSWORD",
-            "level": 0,
-            "email": "u_50971c6d@local"
-          }
-        ]
-      },
-      "streamSettings": {
-        "method": "hysteria",
-        "security": "tls",
-        "tlsSettings": {
-          "alpn": [
-            "h3"
-          ],
-          "certificates": [
-            {
-              "usage": "encipherment",
-              "certificateFile": "/usr/local/etc/xray/cert.pem",
-              "keyFile": "/usr/local/etc/xray/key.pem"
-            }
-          ]
-        },
-        "hysteriaSettings": {
-          "version": 2,
-          "auth": "CHANGEME_HY2_PASSWORD",
-          "udpIdleTimeout": 60
-        }
-      }
-    }
-  ],
-  "outbounds": [
-    {
-      "tag": "proxy-out",
-      "protocol": "socks",
-      "settings": {
-        "address": "100.74.8.111",
-        "port": 7890
-      },
-      "targetStrategy": "AsIs"
-    }
-  ]
-}
diff --git a/ts-relay/server/xray.service b/ts-relay/server/xray.service
deleted file mode 100644
index 0789be6..0000000
--- a/ts-relay/server/xray.service
+++ /dev/null
@@ -1,18 +0,0 @@
-[Unit]
-Description=Xray Service
-Documentation=https://github.com/XTLS/Xray-core
-After=network.target nss-lookup.target
-
-[Service]
-Type=simple
-User=root
-CapabilityBoundingSet=CAP_NET_BIND_SERVICE CAP_NET_RAW
-AmbientCapabilities=CAP_NET_BIND_SERVICE CAP_NET_RAW
-NoNewPrivileges=true
-ExecStart=/usr/local/bin/xray run -config /usr/local/etc/xray/config.json
-Restart=on-failure
-RestartSec=5s
-LimitNOFILE=1048576
-
-[Install]
-WantedBy=multi-user.target
diff --git a/ts-relay/ts-relay-net.sh b/ts-relay/ts-relay-net.sh
deleted file mode 100755
index 14e939b..0000000
--- a/ts-relay/ts-relay-net.sh
+++ /dev/null
@@ -1,37 +0,0 @@
-#!/usr/bin/env bash
-# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
-# ts-relay-net.sh — ensure firewall + reply-path routing for ts-sni-relay.
-# Idempotent: safe to run on every boot / service start.
-# Env overrides: IFACE (default ens3), GW (auto-detected from main table).
-set -euo pipefail
-
-IFACE="${IFACE:-ens3}"
-TABLE=100
-MARK="0x1"
-
-GW="${GW:-$(ip route show table main | awk -v dev="$IFACE" '$0 ~ "via .* dev " dev {print $3; exit}')}"
-if [ -z "${GW:-}" ]; then
-  echo "ts-relay-net: ERROR: no gateway found on $IFACE" >&2
-  exit 1
-fi
-
-# Replies to inbound :443 (relay) must leave via $IFACE (default route points
-# elsewhere, e.g. a VPN/WARP tunnel). Only packets with our MARK use this
-# table, so all other server traffic is untouched. NOTE: SSH (:22) is NOT
-# handled here by design — it lives in ~/vpn (usque/ssh-link.sh, table 101).
-# This slice covers ONLY: control-plane relay + mihomo + xray.
-ip route replace default via "$GW" dev "$IFACE" table $TABLE
-ip rule add priority 1000 fwmark $MARK lookup $TABLE 2>/dev/null || true
-ip rule show | grep -q "fwmark 0x1 lookup 100" || { echo "ts-relay-net: ERROR: rule 1000 missing" >&2; exit 1; }
-iptables -t mangle -C OUTPUT -p tcp --sport 443 -j MARK --set-mark $MARK 2>/dev/null \
-	|| iptables -t mangle -I OUTPUT -p tcp --sport 443 -j MARK --set-mark $MARK
-
-# Open inbound 443 (ufw if present, else raw iptables).
-if command -v ufw >/dev/null 2>&1; then
-  ufw allow 443/tcp >/dev/null 2>&1 || true
-else
-  iptables -C INPUT -p tcp --dport 443 -j ACCEPT 2>/dev/null \
-    || iptables -I INPUT -p tcp --dport 443 -j ACCEPT
-fi
-
-echo "ts-relay-net: OK gw=$GW dev=$IFACE"
diff --git a/ts-relay/ts-sni-relay.py b/ts-relay/ts-sni-relay.py
index 81d78d0..ad8d1d3 100755
--- a/ts-relay/ts-sni-relay.py
+++ b/ts-relay/ts-sni-relay.py
@@ -1,19 +1,41 @@
 #!/usr/bin/env python3
 # Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
-"""TLS SNI relay for *.tailscale.com (bypass IP-blocked controlplane/DERP).
+"""Hardened TLS SNI passthrough relay for *.tailscale.com.

-Listens on 0.0.0.0:PORT, peeks SNI from TLS ClientHello (no TLS termination),
-resolves the SNI hostname live via system DNS and opens TLS upstream with the
-SAME SNI. Only *.tailscale.com is forwarded, everything else is dropped.
+Listens dual-stack on [::]:PORT (falling back to 0.0.0.0:PORT), inspects only
+the TLS ClientHello SNI without terminating TLS, validates the hostname against
+a strict *.tailscale.com RFC pattern, resolves upstream live via system DNS,
+and pipes TCP bytes end-to-end with connection caps and idle timeouts.

-Usage: python3 ts-sni-relay.py [port]   (port 443 needs root)
+Usage: python3 ts-sni-relay.py [port]   (port 443 needs CAP_NET_BIND_SERVICE)
 """
 import asyncio
+import ipaddress
+import re
 import socket
 import sys

+# Strict RFC-1035/1123 subdomain pattern: requires at least one valid label
+# before .tailscale.com (rejects bare apex, leading/trailing hyphens, empty
+# labels such as "..tailscale.com", and non-ASCII bytes).
+ALLOWED_HOST_RE = re.compile(
+    r"^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?"
+    r"(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\.tailscale\.com$"
+)
+MAX_HOSTNAME_LEN = 253
+# RFC 5246 caps a single TLS plaintext record payload at 16384 bytes (+5 header).
+MAX_TLS_RECORD_LEN = 16384
+MAX_CONNS = 256
+HANDSHAKE_TIMEOUT = 10.0
+UPSTREAM_TIMEOUT = 10.0
+IDLE_TIMEOUT = 300.0
+CLOSE_TIMEOUT = 2.0
+
+_active_conns = 0
+
+
 def _parse_port(argv: list[str]) -> int:
-    """Return listen port from argv with validation."""
+    """Validate optional CLI listen port (1-65535); defaults to 443."""
     if len(argv) <= 1:
         return 443
     try:
@@ -28,25 +50,30 @@ def _parse_port(argv: list[str]) -> int:


 LISTEN_PORT = _parse_port(sys.argv)
-ALLOWED_SUFFIX = b".tailscale.com"
-READ_TIMEOUT = 10


 def parse_sni(data: bytes) -> bytes | None:
-    """Extract SNI hostname from a TLS ClientHello. Returns None if unparseable."""
+    """Extract the SNI hostname bytes from a TLS ClientHello record.
+
+    Why: Allows routing *.tailscale.com without terminating client TLS.
+    Edge cases: Returns None on truncated records, non-ClientHello handshakes,
+    missing server_name extension, or malformed length fields.
+    """
     try:
         if len(data) < 5 or data[0] != 0x16:
-            return None  # not TLS handshake
+            return None
         rec_len = int.from_bytes(data[3:5], "big")
-        if len(data) < 5 + rec_len:
-            return None  # fragmented, caller should read more
-        hs = data[5:]
+        if rec_len > MAX_TLS_RECORD_LEN or len(data) < 5 + rec_len:
+            return None
+        # Slice strictly to the first TLS record boundary to ignore trailing bytes.
+        hs = data[5:5 + rec_len]
         if len(hs) < 4 or hs[0] != 0x01:
-            return None  # not ClientHello
+            return None
         hs_len = int.from_bytes(hs[1:4], "big")
         if len(hs) < 4 + hs_len:
             return None
-        p = 4 + 2 + 32  # skip hs header + client_version + random
+        # Skip handshake header (4), client_version (2), and random (32).
+        p = 4 + 2 + 32
         if p + 1 > len(hs):
             return None
         sid_len = hs[p]
@@ -63,26 +90,27 @@ def parse_sni(data: bytes) -> bytes | None:
             return None
         ext_total = int.from_bytes(hs[p:p + 2], "big")
         p += 2
-        end = p + ext_total
-        while p + 4 <= min(end, len(hs)):
+        end = min(p + ext_total, len(hs))
+        while p + 4 <= end:
             etype = int.from_bytes(hs[p:p + 2], "big")
             elen = int.from_bytes(hs[p + 2:p + 4], "big")
             p += 4
-            if p + elen > len(hs):
+            if p + elen > end:
                 break
-            if etype == 0:  # server_name
+            if etype == 0:  # TLS extension: server_name
                 ed = hs[p:p + elen]
                 if len(ed) < 2:
                     return None
                 lst_len = int.from_bytes(ed[0:2], "big")
+                lst_end = min(2 + lst_len, len(ed))
                 q = 2
-                while q + 3 <= len(ed):
+                while q + 3 <= lst_end:
                     ntype = ed[q]
                     nlen = int.from_bytes(ed[q + 1:q + 3], "big")
                     q += 3
-                    if q + nlen > len(ed):
+                    if q + nlen > lst_end:
                         break
-                    if ntype == 0:
+                    if ntype == 0:  # host_name
                         return bytes(ed[q:q + nlen])
                     q += nlen
                 return None
@@ -92,10 +120,37 @@ def parse_sni(data: bytes) -> bytes | None:
         return None


-async def pipe(reader: asyncio.StreamReader, writer: asyncio.StreamWriter):
+def validate_host(sni: bytes | None) -> str | None:
+    """Validate SNI bytes as a lowercase RFC *.tailscale.com hostname.
+
+    Returns normalized ASCII hostname string on match, or None on rejection.
+    """
+    if not sni or len(sni) > MAX_HOSTNAME_LEN:
+        return None
+    try:
+        host = sni.decode("ascii").lower()
+    except UnicodeDecodeError:
+        return None
+    if not ALLOWED_HOST_RE.fullmatch(host):
+        return None
+    return host
+
+
+async def close_writer(writer: asyncio.StreamWriter) -> None:
+    """Close an asyncio StreamWriter and await transport cleanup safely."""
+    try:
+        if not writer.is_closing():
+            writer.close()
+        await asyncio.wait_for(writer.wait_closed(), timeout=CLOSE_TIMEOUT)
+    except Exception:
+        pass
+
+
+async def pipe(reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
+    """Copy bytes from reader to writer until EOF, idle timeout, or error."""
     try:
         while True:
-            chunk = await reader.read(65536)
+            chunk = await asyncio.wait_for(reader.read(65536), timeout=IDLE_TIMEOUT)
             if not chunk:
                 break
             writer.write(chunk)
@@ -103,69 +158,121 @@ async def pipe(reader: asyncio.StreamReader, writer: asyncio.StreamWriter):
     except Exception:
         pass
     finally:
+        await close_writer(writer)
+
+
+async def resolve_upstream(host: str) -> str | None:
+    """Resolve host via live system DNS (AF_UNSPEC, IPv4 preferred).
+
+    Safety: Rejects loopback and unspecified addresses to prevent local
+    self-loops, while intentionally permitting Mihomo fake-IP ranges
+    (198.18.0.0/16 and fdfe:dcba:9876::/64) used by the host TUN layer.
+    """
+    loop = asyncio.get_running_loop()
+    try:
+        infos = await asyncio.wait_for(
+            loop.getaddrinfo(host, 443, family=socket.AF_UNSPEC, type=socket.SOCK_STREAM),
+            timeout=HANDSHAKE_TIMEOUT,
+        )
+    except (socket.gaierror, asyncio.TimeoutError, OSError):
+        return None
+
+    # Prefer IPv4 addresses first, then fall back to IPv6.
+    ordered = [i for i in infos if i[0] == socket.AF_INET] + [
+        i for i in infos if i[0] == socket.AF_INET6
+    ]
+    for info in ordered:
+        ip_str = info[4][0]
         try:
-            writer.close()
-        except Exception:
-            pass
+            addr = ipaddress.ip_address(ip_str)
+        except ValueError:
+            continue
+        if addr.is_loopback or addr.is_unspecified or addr.is_multicast:
+            continue
+        return ip_str
+    return None


-async def handle(client_r: asyncio.StreamReader, client_w: asyncio.StreamWriter):
+async def handle(client_r: asyncio.StreamReader, client_w: asyncio.StreamWriter) -> None:
+    """Handle one incoming TCP connection and relay valid *.tailscale.com TLS."""
+    global _active_conns
     peer = client_w.get_extra_info("peername")
+
+    # Shed excess connections immediately before reading to protect FDs.
+    if _active_conns >= MAX_CONNS:
+        print(f"drop max_conns={MAX_CONNS} from={peer}", flush=True)
+        await close_writer(client_w)
+        return
+
+    _active_conns += 1
+    up_w: asyncio.StreamWriter | None = None
     buf = b""
+    loop = asyncio.get_running_loop()
+    deadline = loop.time() + HANDSHAKE_TIMEOUT
     try:
-        # Read full first TLS record (may arrive fragmented)
+        # Read the complete first TLS ClientHello record under one cumulative deadline;
+        # reject non-TLS traffic immediately on byte 0.
         while True:
-            chunk = await asyncio.wait_for(client_r.read(4096), READ_TIMEOUT)
+            remaining = deadline - loop.time()
+            if remaining <= 0:
+                print(f"drop handshake_timeout from={peer}", flush=True)
+                return
+            chunk = await asyncio.wait_for(client_r.read(4096), timeout=remaining)
             if not chunk:
-                client_w.close()
                 return
             buf += chunk
-            if len(buf) >= 5 and buf[0] == 0x16:
+            if buf[0] != 0x16:
+                print(f"drop non-tls first_byte=0x{buf[0]:02x} from={peer}", flush=True)
+                return
+            if len(buf) >= 5:
                 rec_len = int.from_bytes(buf[3:5], "big")
+                if rec_len > MAX_TLS_RECORD_LEN:
+                    print(f"drop oversized_tls_record={rec_len} from={peer}", flush=True)
+                    return
                 if len(buf) >= 5 + rec_len:
                     break
-            if len(buf) > 65536:
-                client_w.close()
+            if len(buf) > 5 + MAX_TLS_RECORD_LEN:
                 return
+
         sni = parse_sni(buf)
-        if not sni or not sni.lower().endswith(ALLOWED_SUFFIX):
-            print(f"drop non-tailscale sni={sni!r} from={peer}", flush=True)
-            client_w.close()
+        host = validate_host(sni)
+        if not host:
+            print(f"drop invalid_or_disallowed_sni={sni!r} from={peer}", flush=True)
             return
-        host = sni.decode("ascii", "ignore")
-        # Resolve live via system DNS (NOT pinned: follows infra changes)
-        loop = asyncio.get_running_loop()
-        try:
-            infos = await loop.getaddrinfo(host, 443, family=socket.AF_INET, type=socket.SOCK_STREAM)
-        except socket.gaierror:
-            infos = []
-        if not infos:
+
+        ip = await resolve_upstream(host)
+        if not ip:
             print(f"dns fail host={host}", flush=True)
-            client_w.close()
             return
-        ip = infos[0][4][0]
-        # Plain TCP upstream (NO local TLS handshake!): the client's own
-        # ClientHello is forwarded verbatim so the TLS session stays
-        # end-to-end with the original SNI. Terminating here would break it.
+
+        # Open plain TCP upstream (no TLS termination) and forward ClientHello verbatim.
         up_r, up_w = await asyncio.wait_for(
             asyncio.open_connection(ip, 443),
-            READ_TIMEOUT,
+            timeout=UPSTREAM_TIMEOUT,
         )
         print(f"relay {peer} sni={host} -> {ip}", flush=True)
-        up_w.write(buf)  # forward the buffered ClientHello bytes verbatim
+        up_w.write(buf)
         await up_w.drain()
         await asyncio.gather(pipe(client_r, up_w), pipe(up_r, client_w))
-    except Exception as e:
-        print(f"conn error from={peer}: {e!r}", flush=True)
-        try:
-            client_w.close()
-        except Exception:
-            pass
+    except Exception as exc:
+        print(f"conn error from={peer}: {exc!r}", flush=True)
+    finally:
+        if up_w is not None:
+            await close_writer(up_w)
+        await close_writer(client_w)
+        _active_conns -= 1


-async def main():
-    srv = await asyncio.start_server(handle, "0.0.0.0", LISTEN_PORT)
-    print(f"ts-sni-relay listening on 0.0.0.0:{LISTEN_PORT}", flush=True)
+async def main() -> None:
+    """Start the dual-stack SNI relay server and serve until stopped."""
+    try:
+        sock = socket.create_server(("::", LISTEN_PORT), family=socket.AF_INET6, dualstack_ipv6=True)
+        srv = await asyncio.start_server(handle, sock=sock)
+        bind_desc = f"[::]:{LISTEN_PORT} (dual-stack)"
+    except OSError:
+        srv = await asyncio.start_server(handle, "0.0.0.0", LISTEN_PORT)
+        bind_desc = f"0.0.0.0:{LISTEN_PORT} (ipv4-only)"
+    print(f"ts-sni-relay listening on {bind_desc}", flush=True)
     async with srv:
         await srv.serve_forever()

diff --git a/ts-relay/ts-sni-relay.service b/ts-relay/ts-sni-relay.service
index 413c55d..b2311fe 100644
--- a/ts-relay/ts-sni-relay.service
+++ b/ts-relay/ts-sni-relay.service
@@ -1,16 +1,22 @@
 [Unit]
-Description=TLS SNI relay for *.tailscale.com (bypass IP block on control-plane/DERP)
+Description=TLS SNI relay for *.tailscale.com (control-plane/DERP passthrough)
 After=network-online.target
 Wants=network-online.target

 [Service]
 Type=simple
-User=root
-# Re-ensure firewall + reply-path routing on every start (reboot-safe, idempotent).
-ExecStartPre=/usr/local/bin/ts-relay-net.sh
+User=ts-relay
+Group=ts-relay
 ExecStart=/usr/bin/python3 /usr/local/bin/ts-sni-relay.py 443
 Restart=always
 RestartSec=3
+AmbientCapabilities=CAP_NET_BIND_SERVICE
+CapabilityBoundingSet=CAP_NET_BIND_SERVICE
+NoNewPrivileges=true
+ProtectSystem=strict
+ProtectHome=true
+PrivateTmp=true
+LimitNOFILE=65536
 StandardOutput=journal
 StandardError=journal
```
<!-- END_GIT_DIFF -->
