# Task 07: Mihomo redir-host Real-IP DNS Cutover

**File:** `tasks/completed/07-mihomo-redir-host-real-ip-dns.md`
**Source:** orchestrator
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-12T14:32:02Z
**Submitted:** 2026-12-12T14:22:48Z
**Started:** 2026-12-12T14:14:09Z

## Goal

Switch Mihomo server DNS from `fake-ip` (`198.18.0.1/16`, `fdfe:dcba:9876::1/64`) to `redir-host` over Cloudflare DoH (`1.1.1.1`/`1.0.0.1`) with `cache-algorithm: arc` (Variant A) so host tools and containers such as `blowsh` receive real public IPv4/IPv6 DNS answers without triggering SSRF guards, while preserving `sniffer` + `force-dns-mapping` domain routing on shared CDN IPs.

## Blueprint Reference

- **Approved Variant:** Variant A (`enhanced-mode: redir-host`, `cache-algorithm: arc`, `default-nameserver: [1.1.1.1, 1.0.0.1]`, `nameserver: [https://1.1.1.1/dns-query, https://1.0.0.1/dns-query]`, `nameserver-policy: {'+.ts.net': '100.100.100.100'}`, `direct-nameserver: [1.1.1.1, 1.0.0.1]`, `proxy-server-nameserver: [1.1.1.1, 1.0.0.1]`, `profile.store-fake-ip` and `fake-ip-*` removed).
- **Context Report:** `context-reports/mihomo-redir-host-dns-context.md`.

## Local TODOs

- [x] Step 1: Create and claim Task 07 into `tasks/in-progress/` and lint
- [x] Step 2: Update `mihomo/render-mihomo-config.sh` for `redir-host` + Cloudflare DoH
- [x] Step 3: Update `mihomo/config.example.yaml` to match `redir-host` shape
- [x] Step 4: Add real-IP DNS gate (`ipleak.net` A + AAAA) to `mihomo/probe-mihomo.sh`
- [x] Step 5: Synchronize `mihomo/DECISIONS.md` (`ADR-002` note + `ADR-011`), `mihomo/README.md`, `README.md`, and `CHANGELOG.md`
- [x] Step 6: Run `bash -n`, `DRY_RUN=1`, live deploy (`install-service.sh`), `probe-mihomo.sh`, and `blowsh` `fetch_web` on `https://ipleak.net/`

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` emit `enhanced-mode: redir-host`, `cache-algorithm: arc`, and Cloudflare DoH (`1.1.1.1`/`1.0.0.1`) with zero `fake-ip` or `store-fake-ip` keys
- [x] `mihomo/probe-mihomo.sh` asserts real public IPv4 and global IPv6 DNS resolution for `ipleak.net`
- [x] `mihomo/DECISIONS.md` (`ADR-011`), `mihomo/README.md`, `README.md`, and `CHANGELOG.md` synchronized without stale `fake-ip` server claims
- [x] `rtk test bash mihomo/probe-mihomo.sh` exits `0` (`== ALL-CHECKS-PASSED ==`) after live deploy
- [x] `blowsh` `fetch_web` against `https://ipleak.net/` succeeds without SSRF guard and reports Cloudflare WARP exit IPs

## Verification Evidence

- **Test command:** rtk test bash mihomo/probe-mihomo.sh
- **Expected result:** Exit code 0 (`== ALL-CHECKS-PASSED ==`) with real public IPv4 and global IPv6 DNS for `ipleak.net`
- **Actual result:** `== ALL-CHECKS-PASSED ==` (live deploy + full matrix including real-IP DNS `ipleak.net` A/AAAA, Proton US, WARP v4+v6, UDP/123, `cloudflared`, `ts-sni-relay`, external `:22`/`:443`)
- **Exit code:** 0
- **Additional verified runs:**
  - `rtk test bash -n mihomo/render-mihomo-config.sh` -> exit 0
  - `rtk test bash -n mihomo/probe-mihomo.sh` -> exit 0
  - `rtk test bash -c 'OUT=$(DRY_RUN=1 bash mihomo/render-mihomo-config.sh); ...'` -> `DRY_RUN_REDIR_HOST_OK`, exit 0
  - `sudo -n bash mihomo/install-service.sh` -> `Config test: OK`, `mihomo.service was running: restarted. active=active`, `TUN mihomo0 present`, exit 0
  - `dig +short +time=5 @100.100.100.100 vm15996266.tail1b6fb6.ts.net A` -> `100.105.220.29`, exit 0
  - `blowsh` `fetch_web` on `https://ipleak.net/` (`deadline_ms: 60000`, `wait_ms: 8000`) & `https://ipleak.net/json/` -> zero SSRF error; IPv6 `2a09:bac5:3267:26b4::3db:2b` (Cloudflare, France), IPv4 `104.28.243.189` (Cloudflare, France), DNS `104.23.228.6` / `104.23.230.43` (Cloudflare, France), WebRTC no leak.

## Definition of Done

The task is NOT done unless ALL of the following are true:

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Switching from `fake-ip` to `redir-host` could break domain-based routing on shared CDN IPs if `sniffer` + `force-dns-mapping` were misconfigured, or break Tailscale MagicDNS.
- **Rollback plan:** Revert `mihomo/render-mihomo-config.sh` and re-run `sudo bash mihomo/install-service.sh` to restore `fake-ip` mode.

---

## Execution Log & Reasoning

- **Variant A `redir-host` Cutover:** Switched `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` from `fake-ip` (`198.18.0.1/16`, `fdfe:dcba:9876::1/64`) to `enhanced-mode: redir-host` with `cache-algorithm: arc` and Cloudflare DoH (`1.1.1.1`/`1.0.0.1`), removing `profile.store-fake-ip` and all `fake-ip-*` keys while preserving `tun.inet6-address`, `dns.ipv6: true`, `SKIP_SYSTEM_IPV6_CHECK=1`, and `sniffer` (`force-dns-mapping: true`).
- **Verification Gate & Docs Sync:** Added real-IP DNS assertions (`ipleak.net` public IPv4 + global IPv6) to `mihomo/probe-mihomo.sh`. Updated `mihomo/DECISIONS.md` (`ADR-002` note + `ADR-011`), `mihomo/README.md`, `README.md`, and `CHANGELOG.md`.
- **Live Verification:** Deployed live via `sudo -n bash mihomo/install-service.sh` (`Config test: OK`, `active=active`). `rtk test bash mihomo/probe-mihomo.sh` passed (`== ALL-CHECKS-PASSED ==`, exit 0). Tailscale MagicDNS (`@100.100.100.100`) resolved `100.105.220.29`. `blowsh` `fetch_web` on `https://ipleak.net/` and `https://ipleak.net/json/` succeeded with zero SSRF error, reporting Cloudflare WARP Paris exit IPs (`104.28.243.189` / `2a09:bac5:3267:26b4::3db:2b`), Cloudflare DNS (`104.23.228.6`, `104.23.230.43`), and zero WebRTC leaks.
- Closure (2026-12-12): QA Engineer returned QA_PASSED, Code Reviewer returned APPROVED (PO_REVIEW_PENDING), and Manager issued standalone literal "Approved for closure". Moved task file to tasks/completed/ and committed atomically via custom_context_commit_and_clean_task.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `49d4f9278db202c3379553d7028cb51707ffbd3a`
<!-- END_GIT_DIFF -->
