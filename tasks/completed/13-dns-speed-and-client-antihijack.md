# Task 13: Maximize server DNS speed and harden client against DNS hijacking

**File:** `tasks/completed/13-dns-speed-and-client-antihijack.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-25T14:24:40Z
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
- QA 2026-12-25: VERDICT: QA_PASSED (External Brain QA Engineer first-pass pass across all 10 files, 6/6 mihomo -t, 11/11 _dns_check unit tests, and client anti-hijack checks; CITE: mihomo/render-mihomo-config.sh:400, mihomo/probe-mihomo.sh:149, ts-relay/clients/mihomo-tailscale.yaml:97, ts-relay/clients/mihomo-tailscale.yaml:100).
- Review 2026-12-25: APPROVED / PO_REVIEW_PENDING (External Brain Code Reviewer passed all 6 blast-radius categories; 0 blockers, 0 should-fix, 0 nits).
- PO Closure Approval: Approved for closure at 2026-12-25T14:24:40Z (2026-12-25T15:24:40+01:00).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `0869ee303ea794f7369789c3e38bccf0499b6968`
<!-- END_GIT_DIFF -->
