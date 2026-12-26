# Task 16: Route Grok and xAI through Proton in split presets

**File:** `tasks/completed/16-route-grok-xai-via-proton.md`
**Source:** manager
**Type:** improvement
**Status:** closed
**Finished:** 2026-12-26T05:54:48Z
**Submitted:** 2026-12-26T05:41:23Z
**Started:** 2026-12-26T05:39:30Z
**Estimate:** 1h
**Deadline:** 2026-12-26

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh`
- `mihomo/probe-mihomo.sh`
- `mihomo/config.example.yaml`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `README.md`
- `CHANGELOG.md`

## Goal

Add Grok and xAI to the same Proton split path already used for OpenAI, Anthropic, Google, and Spotify, so `PRESET=full` and `PRESET=split` send those domains through `via-proton` while leaving `x.com` and `twitter.com` on the default WARP exit.

## Manager's Notes

- Original request: add Grok and xAI to AI routing like Google and the other split services, in presets such as `split`. Review first, then implement only after approval.
- Scope confirmed by Manager: Grok and xAI only. Do not route all of `x.com` or `twitter.com` through Proton.
- Track this work in Kanban. Do not implement until the Manager approves the plan.
- Current split contract: `USE_SPLIT_RULES=1` only for `full` and `split`. Inline suffixes plus MetaCubeX `.mrs` providers send AI, Google, and Spotify to `via-proton`. `proton` and `warp` have no split rules.
- Live controller on review day already runs the split shape: 26 rules, AI/Google/Spotify to `via-proton`, `MATCH` to `via-warp`, no Free-NL. Connections for `docs.grok.com` and `docs.x.ai` currently `Match` to `via-warp`.
- Upstream MetaCubeX `xai.mrs` and `xai.list` exist. `xai.list` is `+.grok.com`, `+.grok.x.com`, `+.grokbot.com`, `+.grokipedia.com`, `+.x.ai`. There is no `grok.mrs`. v2fly `data/xai` matches that set. Official xAI quickstart names `api.x.ai`, which `+.x.ai` covers.
- Phone client YAML has no per-service AI rules. Tailscale peers inherit the server split, so `ts-relay/` stays unchanged.
- Keep ads `REJECT` ahead of the new Proton rules. Keep IPv6, the 11 infrastructure guards, ADR-021 tunnel-aligned DNS, and ADR-019 preset gates unchanged.
- Live apply remains a Manager `sudo` step. Hands verification stays non-root and must not read `/etc/wireguard/proton.conf`, `/etc/usque/config.json`, or `/etc/mihomo/config.yaml`.
- ZAC applies: no `git add`, `git commit`, `git checkout`, or `git push`.

## Local TODOs

- [x] Add MetaCubeX `xai` rule-provider, inline Grok/xAI suffixes, and matching `nameserver-policy` entries in `mihomo/render-mihomo-config.sh` for `full` and `split`
- [x] Mirror the same provider, suffixes, and DNS policy in `mihomo/config.example.yaml`
- [x] Extend `mihomo/probe-mihomo.sh` DNS policy and split egress checks for Grok/xAI
- [x] Sync `mihomo/README.md`, `mihomo/DECISIONS.md`, root `README.md`, and `CHANGELOG.md`
- [x] Run non-root verification: `bash -n`, DRY_RUN renders, dummy `mihomo -t`, and probe helper checks

## Acceptance Criteria

- [x] `PRESET=full` and `PRESET=split` renders include rule-provider `xai` from `https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/xai.mrs`, `RULE-SET,xai,via-proton`, and inline `DOMAIN-SUFFIX` rules for `grok.com`, `x.ai`, `grok.x.com`, `grokbot.com`, and `grokipedia.com` to `via-proton`
- [x] The same presets resolve those Grok/xAI names and `rule-set:xai` through `[1.1.1.1#via-proton, 1.0.0.1#via-proton]`
- [x] `PRESET=proton` and `PRESET=warp` still omit split rules and the `xai` provider
- [x] No `DOMAIN-SUFFIX` rule sends `x.com` or `twitter.com` to `via-proton`
- [x] Existing OpenAI, Anthropic, Google, Spotify, ads, IPv6, infrastructure guards, and ADR-021 DNS behavior stay intact
- [x] `mihomo/probe-mihomo.sh` fails closed if the new DNS policy or a Grok/xAI Proton chain is missing under `full` or `split`
- [x] `ts-relay/` is unchanged
- [x] Slice docs, root README, and CHANGELOG describe Grok/xAI as Proton-split traffic

## Verification Evidence

- **Test command:** rtk test --shell bash 'bash /tmp/task16-suite.sh'
- **Expected result:** DRY_RUN `full` and `split` contain `xai` provider, Grok/xAI Proton rules, and `#via-proton` DNS policy; `proton` and `warp` omit them; dummy `mihomo -t` succeeds; exit code 0
- **Actual result:** `rtk test --shell bash 'bash /tmp/task16-suite.sh'` exited 0. Visible tail: `configuration file /home/mohammad/vpn-split-exit/ts-relay/clients/mihomo-tailscale.yaml test is successful`, `PROBE_UNIT_TESTS_22_OF_22_OK`, `TASK16_SUITE_OK`. Earlier suite markers `RENDER_AND_EXCLUSION_INVARIANTS_OK` and the other `mihomo -t` success lines were collapsed by the RTK tail, and the suite uses `set -euo pipefail`, so those gates had to pass before `TASK16_SUITE_OK`. Standalone `CHANGELOG_HEADERS_OK` exit 0. `git --no-pager diff --name-only ts-relay/` printed empty output and exit 0. Stack-skill skip: root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, mihomo/mihomo.service, ts-relay/clients/*.yaml, ts-relay/ts-sni-relay.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t + python unit tests used`.
- **Exit code:** 0

- **Closure gate command:** rtk test --shell bash 'bash /tmp/task16-closure-gate.sh'
- **Closure expected result:** `CLOSURE_INVARIANTS_OK`, 6/6 `test is successful`, `FULL_SUITE_CLOSURE_GATE_OK`, exit code 0
- **Closure actual result:** `rtk test --shell bash 'bash /tmp/task16-closure-gate.sh'` exited 0. Visible tail: `configuration file /home/mohammad/vpn-split-exit/ts-relay/clients/mihomo-tailscale.yaml test is successful` and `FULL_SUITE_CLOSURE_GATE_OK`. Earlier markers `CLOSURE_INVARIANTS_OK` and the other `mihomo -t` success lines were collapsed by the RTK tail. The gate uses `set -euo pipefail`, so those gates had to pass before `FULL_SUITE_CLOSURE_GATE_OK`. Standalone `CHANGELOG_HEADERS_OK` exit 0. `git --no-pager diff --cached --name-only ts-relay/` and `git --no-pager diff --name-only ts-relay/` printed empty output and exit 0. `AGENTS.md` and `docs/conventions.md` name no additional full-suite closure command beyond `rtk test`, `bash -n`, and recorded evidence.
- **Closure exit code:** 0

> Verification runner rule: `[exact command]` is the complete underlying test command. The first verification run MUST use the `rtk test` prefix; record the exact prefixed command above. A raw rerun is allowed only after a failed RTK run for detailed diagnostics.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** A missing `grok.x.com` rule would leave Grok-on-X traffic on WARP. Routing all of `x.com` would pull unrelated X traffic onto Proton. A DNS policy miss would resolve Grok on the WARP path while traffic later exits Proton.
- **Rollback plan:** Revert the renderer, probe, example YAML, and docs, then Manager re-runs the current live preset install. No secret files are edited in place.

---

## Execution Log & Reasoning

- Validation read `AGENTS.md` and `docs/conventions.md`. `DESIGN.md`, `docs/architecture.md`, `docs/data_model.md`, and `.opencode/memory/index.md` were absent and skipped. MCP memory had no namespaces. Cognitive mode is `manual`, so `brain_turn` was not called. The implementation XML did not violate ZAC, secret-file, or `ts-relay/` boundaries.
- `schedule_tasks` wrote Estimate `1h` and Deadline `2026-12-26`. `claim_next` moved the file to `tasks/in-progress/` and wrote Status `in-progress` plus Started `2026-12-26T05:39:30Z`. The `**File:**` header stayed on the backlog path, so it was synced to `tasks/in-progress/16-route-grok-xai-via-proton.md`. Estimate and Deadline were not hand-edited.
- Assumption A1: `mihomo/README.md` ads-order and rule-order lines named the same split set as the routing contract, so those two lines were updated with Grok/xAI to keep the slice docs consistent.
- `mihomo/render-mihomo-config.sh` gained `rule-set:xai`, five Grok/xAI DNS suffixes, the MetaCubeX `xai` provider, five `DOMAIN-SUFFIX` rules, and `RULE-SET,xai,via-proton`, all only under `USE_SPLIT_RULES=1`. Comments state that Grok/xAI stay in the split presets and that `x.com` and `twitter.com` stay on WARP. `bash -n` exited 0.
- `mihomo/config.example.yaml` mirrors the same DNS policy, provider, and rules. Dummy keys were left unchanged.
- `mihomo/probe-mihomo.sh` `_dns_tunnel_check` now requires the xAI policy on `full`/`split`, rejects `+.x.com` and `+.twitter.com`, and rejects the new suffixes on simple presets. `full|split` egress proof adds `chain_assert` for `docs.x.ai` and `grok.com`. `_xai_provider_check` validates `/providers/rules` fail-closed. `bash -n` exited 0.
- Docs sync: `mihomo/README.md`, ADR-023 in `mihomo/DECISIONS.md`, root `README.md`, and one `CHANGELOG.md` bullet under the existing `### Changed` heading.
- Read-only hold check: `https://docs.x.ai/` code=200 size=8192 time=4.383649s; `https://grok.com/` code=200 size=6836 time=4.002329s. Both connections stayed open under `--limit-rate 2k`, which is enough for `chain_assert` to observe the live chain after the Manager applies the new config.
- Live Mihomo was not re-rendered or restarted. No secret files were read. `/tmp/task16-suite.sh` was removed after the suite.
- External Brain [QA Engineer]: VERDICT: QA_PASSED (Pass 1; CITE: mihomo/render-mihomo-config.sh:422, mihomo/render-mihomo-config.sh:516, mihomo/render-mihomo-config.sh:588, mihomo/probe-mihomo.sh:292, mihomo/probe-mihomo.sh:587).
- External Brain [Code Reviewer]: APPROVED -> PO_REVIEW_PENDING (0 [BLOCKER], 0 [SHOULD FIX], 0 [NIT] across 7 staged files; ts-relay/ untouched; full dual-stack IPv4+IPv6 preserved).
- Manager PO Approval: Standalone 'Approved for closure' received in External Brain chat at 2026-12-26T05:44:00Z and verified standalone in Hands chat outside closure XML.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 3d4a0d6..8dd2cb6 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -57,6 +57,7 @@
 - Task 13 (`mihomo/` and `ts-relay/` DNS speed & anti-hijack, server ADR-020 / client ADR-007): switched server Mihomo DNS lists in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` to plain UDP `1.1.1.1`/`1.0.0.1`/`8.8.8.8` (retaining `redir-host`, `arc`, and full IPv6), added `_dns_check` public-IP validation and `dig` ms timing readout to `mihomo/probe-mihomo.sh`, hardened `ts-relay/clients/mihomo-tailscale.yaml` with encrypted `https://free.shecan.ir/dns-query#direct` for direct/IR/Tailscale bootstrap while keeping `tun.dns-hijack` as local anti-leak protection, removed four dead Electro DNS bypass entries (`78.157.42.100/101`), and synced slice docs.
 - Task 14 (`mihomo/` tunnel-aligned server DNS, ADR-021): routed server `dns.nameserver` through each preset's active exit (`#via-proton` for `proton`, `#via-warp` for `warp`/`split`/`full`), added `#via-proton` `nameserver-policy` entries for AI/Google/Spotify in `full` and `split`, removed `8.8.8.8` (eliminating Google Belgium DNS mismatch), kept direct `[1.1.1.1, 1.0.0.1]` bootstrap and full dual-stack IPv4+IPv6 across all presets, added `_dns_tunnel_check` to `mihomo/probe-mihomo.sh`, and synced docs.
 - Task 15 (`mihomo/` Tailscale exit-node DNS routing, ADR-022): bound Mihomo local DNS listener `198.19.0.1:53` on `lo` and added direct `+.tailscale.com`/`.io` policies in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml`; added `mihomo/tailscale-dns-hook.sh` (installed via `mihomo/install-service.sh`, wired in `mihomo/mihomo.service` `prepare`/`enable`/`disable` hooks) to route VPS `tailscaled` upstream DNS through `198.19.0.1` and restore original resolvers on stop; extended `mihomo/probe-mihomo.sh` with `listen: 198.19.0.1:53`, wildcard `:53`, `@100.100.100.100` dual-stack `A`/`AAAA`, and `_tailscale_dns_leak_check` checks; synced `mihomo/README.md` and `mihomo/DECISIONS.md`.
+- Task 16 (`mihomo/` Grok/xAI Proton split, ADR-023): routed Grok and xAI through `via-proton` in `full` and `split` with the MetaCubeX `xai` provider, inline suffixes, and matching `#via-proton` DNS policy, while leaving `x.com` and `twitter.com` on WARP.

 ### Removed

diff --git a/README.md b/README.md
index da1011d..e3d849e 100644
--- a/README.md
+++ b/README.md
@@ -1,12 +1,12 @@
 # vpn-split-exit

-Headless-Linux exit node where **one Mihomo process** owns all routing and both upstream tunnels. Domain/SNI matching routes AI services, Google, and Spotify through a **Proton WireGuard** outbound (US), while all other traffic exits through a **native Cloudflare WARP MASQUE** outbound (`type: masque`). The host advertises itself as a **Tailscale exit node**, so peers inherit the split. Full IPv4 + IPv6 on both exits.
+Headless-Linux exit node where **one Mihomo process** owns all routing and both upstream tunnels. Domain/SNI matching routes AI services (OpenAI, Anthropic, Gemini, Grok/xAI), Google, and Spotify through a **Proton WireGuard** outbound (US), while all other traffic exits through a **native Cloudflare WARP MASQUE** outbound (`type: masque`). The host advertises itself as a **Tailscale exit node**, so peers inherit the split. Full IPv4 + IPv6 on both exits.

 ## How It Works

 ```
 host apps ─┐
-Tailscale  ├─► mihomo0 TUN (rule 9000 / table 2022) ─┬─► via-proton    (type: wireguard, US) AI · Google · Spotify
+Tailscale  ├─► mihomo0 TUN (rule 9000 / table 2022) ─┬─► via-proton    (type: wireguard, US) AI (incl. Grok/xAI) · Google · Spotify
 Docker ────┘                                          ├─► via-warp      (type: masque, 443/QUIC) everything else
                                                       ├─► via-physical  (ens3) replies for public :22 · :443
                                                       └─► via-tailscale (tailscale0) 100.64.0.0/10 · *.ts.net
diff --git a/mihomo/DECISIONS.md b/mihomo/DECISIONS.md
index b335273..baa74c6 100644
--- a/mihomo/DECISIONS.md
+++ b/mihomo/DECISIONS.md
@@ -406,3 +406,19 @@ ships a release containing the fix, then pin that release instead.

 **Consequences:** Every exit-node DNS query from both official Tailscale clients and Mihomo `type: tailscale` clients now transits Mihomo's active preset tunnel with zero `194.76.154.0/24` or Google Brussels leak. Rollback: `sudo systemctl stop mihomo` automatically restores `/etc/mihomo/resolv.pre-tailscale.orig` and removes `198.19.0.1/32` from `lo`; reverting the commit and running `sudo PRESET=proton bash mihomo/install-service.sh` rolls back completely.

+## ADR-023 (2026-12-26): Route Grok and xAI via Proton in full and split presets
+
+**Status:** Accepted (Manager-approved Grok/xAI-only scope; complements ADR-019 preset gates and ADR-021 tunnel-aligned DNS).
+
+**Context:** Live `full`/`split` routing already sent OpenAI, Anthropic, Google, and Spotify to `via-proton`, while Grok and xAI fell through `MATCH` to `via-warp`. MetaCubeX `meta-rules-dat` publishes `geosite/xai.mrs` and `geosite/xai.list`. The verified list is `+.grok.com`, `+.x.ai`, `+.grok.x.com`, `+.grokbot.com`, and `+.grokipedia.com`. There is no `grok.mrs`. `+.x.ai` covers `api.x.ai` and `docs.x.ai`. `grok.x.com` is not covered by `grok.com`, and routing all of `x.com` or `twitter.com` would pull unrelated X traffic onto Proton.
+
+**Decision:**
+- Keep Grok/xAI split rules inside `USE_SPLIT_RULES=1` only, so `PRESET=full` and `PRESET=split` emit them and `PRESET=proton`/`PRESET=warp` omit them.
+- Add belt-and-braces inline `DOMAIN-SUFFIX` rules for `grok.com`, `x.ai`, `grok.x.com`, `grokbot.com`, and `grokipedia.com`, plus MetaCubeX provider `xai` at `https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/xai.mrs` and `RULE-SET,xai,via-proton`, in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml`.
+- Mirror ADR-021 by resolving those five suffixes and `rule-set:xai` through `[1.1.1.1#via-proton, 1.0.0.1#via-proton]`.
+- Explicitly exclude `x.com` and `twitter.com` from Proton DNS policy and Proton rules so the rest of X stays on the default WARP exit.
+- Extend `mihomo/probe-mihomo.sh` with fail-closed `_dns_tunnel_check` coverage for the new policy, `chain_assert` proofs for `docs.x.ai` and `grok.com` under `full`/`split`, and `_xai_provider_check` against `/providers/rules`.
+- Leave `ts-relay/` untouched. Tailscale peers inherit the server split, and the phone client YAML has no per-service AI rules.
+
+**Consequences:** Grok and xAI DNS and traffic exit Proton US in `full` and `split`, matching the existing AI split, without moving `x.com` or `twitter.com`. Ads `REJECT` stays ahead of the new Proton rules. Rollback: revert the renderer, example YAML, probe, and docs, then the Manager re-runs the current live preset install. No secret files are edited in place.
+
diff --git a/mihomo/README.md b/mihomo/README.md
index dc52ae6..6112b2b 100644
--- a/mihomo/README.md
+++ b/mihomo/README.md
@@ -23,8 +23,8 @@ Mihomo decides every route and transports both tunnels in one process.

 | Traffic | Exit | Mechanism |
 |---|---|---|
-| Ads & trackers | REJECT (immediate) | RULE-SET provider category-ads-all (MetaCubeX .mrs) after physical/Tailscale/private guards and before AI/Google/Spotify; disable with ADS_BLOCK_ENABLED=0 (ADR-018) |
-| AI services (OpenAI/ChatGPT, Anthropic/Claude, Gemini) | Proton US via WireGuard outbound `via-proton` | inline suffixes + RULE-SET providers `openai`, `anthropic`, `google` |
+| Ads & trackers | REJECT (immediate) | RULE-SET provider category-ads-all (MetaCubeX .mrs) after physical/Tailscale/private guards and before AI/Google/Spotify/Grok/xAI; disable with ADS_BLOCK_ENABLED=0 (ADR-018) |
+| AI services (OpenAI/ChatGPT, Anthropic/Claude, Gemini, Grok/xAI) | Proton US via WireGuard outbound `via-proton` | inline suffixes + RULE-SET providers `openai`, `anthropic`, `xai`, `google`; `x.com` and `twitter.com` stay on `via-warp` (ADR-023) |
 | Google services | Proton | RULE-SET `google` + `GEOIP,google,no-resolve` belt-and-braces |
 | Spotify | Proton | inline suffixes + RULE-SET `spotify` |
 | SSH :22 replies/control | Physical `ens3` | `SRC-PORT,22` rule (Mihomo owns replies; kernel marks retired) |
@@ -49,10 +49,10 @@ Dry-runs are always masked.

 | Preset | Outbounds | Split rules | `ADS_BLOCK_ENABLED` default | Sniffer | DNS |
 |---|---|---|---|---|---|
-| `full` (default) | `via-proton`, `via-warp`, `via-free-nl` | ads `REJECT`, AI/Google/Spotify → `via-proton`, porn/torrent → `via-free-nl`, `MATCH,via-warp` | `1` | on | `#via-warp` + split `#via-proton` (ADR-021) |
+| `full` (default) | `via-proton`, `via-warp`, `via-free-nl` | ads `REJECT`, AI/Google/Spotify/Grok/xAI → `via-proton`, porn/torrent → `via-free-nl`, `MATCH,via-warp` | `1` | on | `#via-warp` + split `#via-proton` (ADR-021) |
 | `proton` | `via-proton` | none (`MATCH,via-proton`) | `0` (opt-in `1`) | off unless ads `1` | `#via-proton` (ADR-021) |
 | `warp` | `via-warp` | none (`MATCH,via-warp`) | `0` (opt-in `1`) | off unless ads `1` | `#via-warp` (ADR-021) |
-| `split` | `via-proton`, `via-warp` | ads `REJECT`, AI/Google/Spotify → `via-proton`, `MATCH,via-warp` (no Free-NL) | `1` | on | `#via-warp` + split `#via-proton` (ADR-021) |
+| `split` | `via-proton`, `via-warp` | ads `REJECT`, AI/Google/Spotify/Grok/xAI → `via-proton`, `MATCH,via-warp` (no Free-NL) | `1` | on | `#via-warp` + split `#via-proton` (ADR-021) |

 Every preset keeps the 11 infrastructure guards, Docker bridge capture, and `cloudflared` UID exclusion.

@@ -124,6 +124,6 @@ sudo systemctl disable --now mihomo.service
   TUN table (loop avoidance, ADR-006/010).
 - `route-exclude-address` always contains the physical subnet and Docker
   bridge networks — host→container traffic must never enter the TUN.
-- Rule order is priority: physical/Tailscale/private guards first, category-ads-all REJECT second, AI/Google/Spotify third, free-NL porn/torrent signals fourth, MATCH last.
+- Rule order is priority: physical/Tailscale/private guards first, category-ads-all REJECT second, AI/Google/Spotify/Grok/xAI third, free-NL porn/torrent signals fourth, MATCH last.
 - IPv6 guards mirror the IPv4 ones: the Tailscale ULA rule sits before
   `SRC-PORT,443`, and private/link-local v6 exits `via-physical`.
diff --git a/mihomo/config.example.yaml b/mihomo/config.example.yaml
index 020c919..c1d390e 100644
--- a/mihomo/config.example.yaml
+++ b/mihomo/config.example.yaml
@@ -57,12 +57,18 @@ dns:
     '+.tailscale.io': [1.1.1.1, 1.0.0.1]
     'rule-set:openai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     'rule-set:anthropic': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    'rule-set:xai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     'rule-set:google': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     'rule-set:spotify': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.openai.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.chatgpt.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.anthropic.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.claude.ai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.grok.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.x.ai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.grok.x.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.grokbot.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.grokipedia.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.gemini.google.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.googleapis.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.spotify.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
@@ -149,6 +155,14 @@ rule-providers:
     proxy: DIRECT
     path: ./rules/anthropic.mrs
     url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/anthropic.mrs
+  xai:
+    type: http
+    behavior: domain
+    format: mrs
+    interval: 86400
+    proxy: DIRECT
+    path: ./rules/xai.mrs
+    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/xai.mrs
   google:
     type: http
     behavior: domain
@@ -199,12 +213,18 @@ rules:
   - DOMAIN-SUFFIX,chatgpt.com,via-proton
   - DOMAIN-SUFFIX,anthropic.com,via-proton
   - DOMAIN-SUFFIX,claude.ai,via-proton
+  - DOMAIN-SUFFIX,grok.com,via-proton
+  - DOMAIN-SUFFIX,x.ai,via-proton
+  - DOMAIN-SUFFIX,grok.x.com,via-proton
+  - DOMAIN-SUFFIX,grokbot.com,via-proton
+  - DOMAIN-SUFFIX,grokipedia.com,via-proton
   - DOMAIN-SUFFIX,gemini.google.com,via-proton
   - DOMAIN-SUFFIX,googleapis.com,via-proton
   - DOMAIN-SUFFIX,spotify.com,via-proton
   - DOMAIN-SUFFIX,scdn.co,via-proton
   - RULE-SET,openai,via-proton
   - RULE-SET,anthropic,via-proton
+  - RULE-SET,xai,via-proton
   - RULE-SET,google,via-proton
   - RULE-SET,spotify,via-proton
   - GEOIP,google,via-proton,no-resolve
diff --git a/mihomo/probe-mihomo.sh b/mihomo/probe-mihomo.sh
index 4a792f2..fb0b4e1 100755
--- a/mihomo/probe-mihomo.sh
+++ b/mihomo/probe-mihomo.sh
@@ -287,16 +287,34 @@ for ctrl in ("+.tailscale.com", "+.tailscale.io"):
         raise SystemExit(1)

 policy_text = "\n".join(policy_lines)
+xai_domains = ("+.grok.com", "+.x.ai", "+.grok.x.com", "+.grokbot.com", "+.grokipedia.com")
 if preset in ("full", "split"):
-    for rs in ("rule-set:openai", "rule-set:anthropic", "rule-set:google", "rule-set:spotify"):
+    for rs in ("rule-set:openai", "rule-set:anthropic", "rule-set:xai", "rule-set:google", "rule-set:spotify"):
         if not any(rs in pl and "1.1.1.1#via-proton" in pl and "1.0.0.1#via-proton" in pl for pl in policy_lines):
             print(f"missing #via-proton nameserver-policy for {rs}")
             raise SystemExit(1)
+    for dom in xai_domains:
+        if not any(
+            re.match(rf"^['\"]?{re.escape(dom)}['\"]?\s*:", pl)
+            and "1.1.1.1#via-proton" in pl
+            and "1.0.0.1#via-proton" in pl
+            for pl in policy_lines
+        ):
+            print(f"missing #via-proton nameserver-policy for {dom}")
+            raise SystemExit(1)
+    for forbidden in ("+.x.com", "+.twitter.com"):
+        if any(re.match(rf"^['\"]?{re.escape(forbidden)}['\"]?\s*:", pl) for pl in policy_lines):
+            print(f"forbidden nameserver-policy for {forbidden}")
+            raise SystemExit(1)
     print(f"default=#{want_default}, split=#via-proton, listen=198.19.0.1:53, no 8.8.8.8")
 else:
     if "rule-set:" in policy_text:
         print(f"unexpected rule-set policy in PRESET={preset}")
         raise SystemExit(1)
+    for dom in xai_domains:
+        if any(re.match(rf"^['\"]?{re.escape(dom)}['\"]?\s*:", pl) for pl in policy_lines):
+            print(f"unexpected split domain policy {dom} in PRESET={preset}")
+            raise SystemExit(1)
     print(f"default=#{want_default}, listen=198.19.0.1:53, no 8.8.8.8")
 PY
   )"; then
@@ -548,6 +566,8 @@ case "$PRESET" in
   full|split)
     exit_proof "chatgpt.com" "https://chatgpt.com/cdn-cgi/trace" "US"
     exit_proof "api.openai.com" "https://api.openai.com/cdn-cgi/trace" "US"
+    chain_assert "docs.x.ai" "https://docs.x.ai/" "via-proton"
+    chain_assert "grok.com" "https://grok.com/" "via-proton"
     chain_assert "open.spotify.com" "https://open.spotify.com/" "via-proton"
     chain_assert "gemini.google.com" "https://gemini.google.com/" "via-proton"
     chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-warp"
@@ -564,6 +584,57 @@ case "$PRESET" in
     chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-warp"
     ;;
 esac
+_xai_provider_check() {
+  # Validate /providers/rules JSON for the xai rule-provider (ADR-023):
+  # full|split require HTTP 200 with Domain:MrsRule and positive int ruleCount;
+  # proton|warp require HTTP 200 with xai absent. Fails closed on malformed JSON.
+  local preset="$1" http_code="$2" json_file="$3"
+  if [ "$http_code" != "200" ]; then
+    fail "xai rule-provider check failed (HTTP '${http_code:-err}', expected 200)"
+    return
+  fi
+  local msg
+  if msg="$(PRESET_NAME="$preset" python3 - "$json_file" <<'PY'
+import json, os, sys
+preset = os.environ["PRESET_NAME"]
+try:
+    with open(sys.argv[1], "r", encoding="utf-8") as fh:
+        data = json.load(fh)
+except (OSError, ValueError):
+    print("invalid JSON payload")
+    raise SystemExit(2)
+providers = data.get("providers") if isinstance(data, dict) else None
+if not isinstance(providers, dict):
+    print("missing providers dict")
+    raise SystemExit(2)
+entry = providers.get("xai")
+if preset in ("full", "split"):
+    if not isinstance(entry, dict):
+        print("xai provider missing in /providers/rules")
+        raise SystemExit(1)
+    behavior = entry.get("behavior", "")
+    fmt = entry.get("format", "")
+    count = entry.get("ruleCount")
+    if behavior != "Domain" or fmt != "MrsRule" or isinstance(count, bool) or not isinstance(count, int) or count <= 0:
+        print(f"invalid xai provider metadata ({behavior}:{fmt}:{count!r})")
+        raise SystemExit(3)
+    print(f"{behavior}:{fmt}:{count}")
+else:
+    if "xai" in providers:
+        print(f"unexpected xai provider present under PRESET={preset}")
+        raise SystemExit(1)
+    print(f"absent as expected for PRESET={preset}")
+PY
+  )"; then
+    pass "xai rule-provider ($msg)"
+  else
+    fail "xai rule-provider check failed (${msg:-unknown})"
+  fi
+}
+_xai_prov_tmp="$(mktemp)"
+_xai_prov_code="$(curl -s -o "$_xai_prov_tmp" -w '%{http_code}' -m 5 http://127.0.0.1:9090/providers/rules || true)"
+_xai_provider_check "$PRESET" "$_xai_prov_code" "$_xai_prov_tmp"
+rm -f "$_xai_prov_tmp"

 echo "== Free-NL provider exit (porn category, ADR-014) =="
 if [ "$FREE_NL_ENABLED" = "1" ]; then
diff --git a/mihomo/render-mihomo-config.sh b/mihomo/render-mihomo-config.sh
index 757bd3b..7898505 100755
--- a/mihomo/render-mihomo-config.sh
+++ b/mihomo/render-mihomo-config.sh
@@ -412,18 +412,25 @@ dns:
     '+.tailscale.com': [1.1.1.1, 1.0.0.1]
     '+.tailscale.io': [1.1.1.1, 1.0.0.1]
 YAML_EOF
-  # In full and split presets, resolve Proton-routed AI, Google, and Spotify
-  # domains via #via-proton so their DNS matches their US Proton exit (ADR-021).
+  # In full and split presets, resolve Proton-routed AI (OpenAI, Anthropic,
+  # Grok/xAI), Google, and Spotify domains via #via-proton so their DNS matches
+  # their US Proton exit (ADR-021/023). x.com and twitter.com stay on default WARP.
   if [ "$USE_SPLIT_RULES" = "1" ]; then
     cat <<'SPLIT_DNS_POLICY_EOF'
     'rule-set:openai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     'rule-set:anthropic': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    'rule-set:xai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     'rule-set:google': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     'rule-set:spotify': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.openai.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.chatgpt.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.anthropic.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.claude.ai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.grok.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.x.ai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.grok.x.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.grokbot.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.grokipedia.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.gemini.google.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.googleapis.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
     '+.spotify.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
@@ -506,6 +513,14 @@ YAML_EOF
     proxy: DIRECT
     path: ./rules/anthropic.mrs
     url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/anthropic.mrs
+  xai:
+    type: http
+    behavior: domain
+    format: mrs
+    interval: 86400
+    proxy: DIRECT
+    path: ./rules/xai.mrs
+    url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/xai.mrs
   google:
     type: http
     behavior: domain
@@ -562,19 +577,26 @@ RULES_GUARD_EOF
   if [ -n "$ads_rules_block" ]; then
     printf '%s\n' "$ads_rules_block"
   fi
-  # Domain split rules apply only to full and split presets (ADR-019).
+  # Domain split rules apply only to full and split presets (ADR-019/023).
+  # Grok/xAI are pinned explicitly without pulling x.com or twitter.com onto Proton.
   if [ "$USE_SPLIT_RULES" = "1" ]; then
     cat <<'SPLIT_RULES_EOF'
   - DOMAIN-SUFFIX,openai.com,via-proton
   - DOMAIN-SUFFIX,chatgpt.com,via-proton
   - DOMAIN-SUFFIX,anthropic.com,via-proton
   - DOMAIN-SUFFIX,claude.ai,via-proton
+  - DOMAIN-SUFFIX,grok.com,via-proton
+  - DOMAIN-SUFFIX,x.ai,via-proton
+  - DOMAIN-SUFFIX,grok.x.com,via-proton
+  - DOMAIN-SUFFIX,grokbot.com,via-proton
+  - DOMAIN-SUFFIX,grokipedia.com,via-proton
   - DOMAIN-SUFFIX,gemini.google.com,via-proton
   - DOMAIN-SUFFIX,googleapis.com,via-proton
   - DOMAIN-SUFFIX,spotify.com,via-proton
   - DOMAIN-SUFFIX,scdn.co,via-proton
   - RULE-SET,openai,via-proton
   - RULE-SET,anthropic,via-proton
+  - RULE-SET,xai,via-proton
   - RULE-SET,google,via-proton
   - RULE-SET,spotify,via-proton
   - GEOIP,google,via-proton,no-resolve
```
<!-- END_GIT_DIFF -->
