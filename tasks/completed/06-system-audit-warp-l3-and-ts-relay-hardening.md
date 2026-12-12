# Task 06: System Audit, Native Mihomo WARP L3/L4 Feasibility, and ts-relay Hardening

**File:** `tasks/completed/06-system-audit-warp-l3-and-ts-relay-hardening.md`
**Source:** orchestrator
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-12T13:51:07Z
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
- Closure (2026-12-12): QA Engineer returned QA_PASSED after V1–V3 hotfix, Code Reviewer returned APPROVED (PO_REVIEW_PENDING) after N1–N3 polish, and Manager issued standalone literal "Approved for closure". Moved task file to tasks/completed/ and committed atomically via custom_context_commit_and_clean_task.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `d1595cd76efad1021c6fc8c1695977163fe4e75f`
<!-- END_GIT_DIFF -->
