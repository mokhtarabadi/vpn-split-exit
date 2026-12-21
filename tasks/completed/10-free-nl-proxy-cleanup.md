# Task 10: Switch the free proxy exit to Netherlands and remove US leftovers

**File:** `tasks/completed/10-free-nl-proxy-cleanup.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-21T20:05:34Z
**Submitted:** 2026-12-21T19:43:08Z
**Started:** 2026-12-21T19:41:48Z

## Source Context

## Goal

Point the optional free-proxy exit at the Netherlands clash subscription, accept every proxy type that file publishes, delete the US provider name and cache, and leave Proton WireGuard and WARP MASQUE unchanged.

## Manager's Notes

Cleanup leftovers locally and on the host. Switch the free proxy from US to NL. Use all proxy types the subscription offers. Apply the change and sync the live service. Keep WARP and Proton as they are. No `clash-NL.yaml` exists under `by-country/`; the live file is `output/country/NL/clash-0001.yaml` (ss, vless, vmess, trojan, hysteria2). The sing-box and v2ray files beside it are the same nodes in other client formats.

## Local TODOs

- [x] Retarget the renderer, example, probe, and docs from the US provider to the NL provider
- [x] Remove the old provider cache on install
- [x] Verify a dry-run render and, if root is available, re-render the live service

## Acceptance Criteria

- [x] Default subscription URL is the Netherlands clash file and the provider has no type filter
- [x] Rendered names are `free-nl` and `via-free-nl`; `free-us` and `via-free-us` are absent from the renderer, example, and probe
- [x] `via-proton` stays `type: wireguard` and `via-warp` stays `type: masque`
- [x] Install removes `/etc/mihomo/providers/free-us.yaml` when that leftover exists

## Verification Evidence

Hotfix steps: legacy env and URL guards, cache delete only after a successful restart, probe HTTP 404 and leftover checks, live NL list check. All four steps are done in the repo.

- **Subscription (blowsh, 2026-12-21):** `output/country/NL` contains `clash-0001.yaml` (482785 bytes), `singbox-0001.json`, and `v2ray-base64-0001.txt`. No `clash-0002.yaml` and no other `clash-*.yaml`. `clash-0001.yaml` starts with `proxies:` and is non-empty. Proxy `type` counts: ss 111, vless 694, hysteria2 43, trojan 7, vmess 389. The file also has one `url-test` group and one `select` group. Those are not proxy types.
- **Syntax:** `bash -euo pipefail -c 'bash -n mihomo/render-mihomo-config.sh; bash -n mihomo/install-service.sh; bash -n mihomo/probe-mihomo.sh; echo SYNTAX_OK'` printed `SYNTAX_OK`, exit 0.
- **Render and example:** the PyYAML script printed eight `NEG_OK` lines and `RENDER_AND_EXAMPLE_QA_OK`, exit 0. Default and empty `FREE_NL_URL` both render the NL URL, `via-free-nl`, no filter, Proton `wireguard`, WARP `masque`. `FREE_NL_ENABLED=0` drops the free exit. Legacy `FREE_US_*`, a bad scheme, and whitespace, newline, `#`, or quote in the URL each exit 1.
- **Install order:** `bash -euo pipefail -c 'bash -n mihomo/install-service.sh; echo "INSTALL_SYNTAX_OK"'` printed `INSTALL_SYNTAX_OK`, exit 0. The three-branch check printed `INSTALL_ALL_BRANCHES_OK:reload=84,if=95,elif=104,else=110,fi=125`, exit 0. The active branch deletes the US cache after restart and `systemctl is-active --quiet mihomo`. The enable branch does the same after `systemctl enable --now`. The inactive branch deletes it only inside `if ! systemctl is-active --quiet mihomo`.
- **Leftover scan:** renderer, example, and probe mention `FREE_US` / `free-us` / `via-free-us` only in the rejection and absence checks. Other hits are ADR-012 history, ADR-014 removal text, the changelog, and the install `rm`.
- **Probe harness:** sliced at `echo "== IPv6 =="` so later checks were not run. Printed `PROBE_OFFLINE_QA_OK`, exit 0. Disabled 404 passes. Invalid toggle, legacy env, HTTP 000, HTTP 500, a live `via-free-us`, and a live `free-us` provider each exit 1.
- **mihomo -t (dry run):** `DRY_RUN=1` render into a temp dir, then `mihomo -t -f "$TMPD/config.yaml" -d "$TMPD"`, exit 1. Log: `failed to parse private key` on the dummy MASQUE key. Temp dir removed.
- **Live host:** `sudo bash mihomo/install-service.sh` exit 0. Real-key `mihomo -t` reported config test OK. `mihomo.service` restarted `active=active`. TUN `mihomo0` present. `/etc/mihomo/providers/free-us.yaml` is absent and `free-nl.yaml` is present.
- **Live probe:** `sudo bash mihomo/probe-mihomo.sh` exit 0 and printed `ALL-CHECKS-PASSED`. Controller check: `via-free-nl` HTTP 200, type URLTest, 1244 nodes; `via-free-us` HTTP 404; `/providers/proxies` lists only `default` and `free-nl`.

## Definition of Done

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** The NL list is smaller or slower than the US list, so the url-test pick changes and some sites get a different exit IP. A failed live render aborts before restart.
- **Rollback plan:** Re-render with the previous US URL by setting `FREE_NL_URL` to the old clash-US address, or set `FREE_NL_ENABLED=0` and re-run `sudo bash mihomo/install-service.sh`.

---

## Execution Log & Reasoning

Assumption A1: "all types" means every proxy type inside the Netherlands clash document, with no name or protocol filter. The sing-box JSON and v2ray base64 files next to it repeat the same nodes for other clients, so they are not loaded.

The renderer default is `FREE_NL_URL` pointing at `output/country/NL/clash-0001.yaml`. The group is `via-free-nl`. There is no type filter. `override.skip-cert-verify` stays false. `FREE_US_ENABLED` and `FREE_US_URL` now make the renderer exit 1, and `FREE_NL_URL` must be a plain http(s) URL. `install-service.sh` deletes `/etc/mihomo/providers/free-us.yaml` after a restart or a fresh start once `systemctl is-active --quiet mihomo` succeeds, and also when the service is confirmed inactive. `via-proton` and `via-warp` were not edited.

Live sync ran after approval. Install exit 0 restarted `mihomo` onto `free-nl`. Probe exit 0 printed `ALL-CHECKS-PASSED`. The retired US cache is gone.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
**Factual Git Diff:** Stored in Commit Hash: `15dedae053e35c748518a97d1b6f1f66e9271d92`
<!-- END_GIT_DIFF -->
