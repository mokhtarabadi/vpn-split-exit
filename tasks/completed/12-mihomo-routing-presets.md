# Task 12: Add selectable routing presets to server Mihomo config

**File:** `tasks/qa/12-mihomo-routing-presets.md`
**Source:** manager
**Type:** feature
**Status:** in-progress
**Submitted:** 2026-12-25T13:08:16Z
**Started:** 2026-12-25T13:05:22Z

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh`
- `mihomo/install-service.sh`
- `mihomo/probe-mihomo.sh`
- `mihomo/config.example.yaml`
- `mihomo/mihomo.service`
- `mihomo/ipv6-forwarding.conf`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `README.md`
- `CHANGELOG.md`

## Goal

Add selectable `PRESET=full|proton|warp|split` generation, install, and probe support for the server Mihomo routing layer while preserving 100% IPv6, mandatory infrastructure guards, and `ADR-011` direct Cloudflare DoH DNS, enabling clean single-command deployment of `PRESET=proton`.

## Manager's Notes

- Keep the current full split setup as default (`PRESET=full`).
- Add four selectable presets:
  - `full`: current setup (ads `REJECT`, AI/Google/Spotify -> `via-proton`, porn/torrent -> `via-free-nl`, default -> `via-warp`).
  - `proton`: simple all-Proton mode (no split routing rules, everything -> `via-proton`, immediate deployment target).
  - `warp`: simple all-WARP mode (no split routing rules, everything -> `via-warp`).
  - `split`: AI, Google, and Spotify -> `via-proton`, everything else -> `via-warp` (no `via-free-nl`).
- Preserve 100% IPv6 support across all presets (`ipv6: true`, `tun.inet6-address`, `SKIP_SYSTEM_IPV6_CHECK=1`, `ipv6-forwarding.conf`, `dns.ipv6: true`, `dns.ipv6-timeout: 300`, IPv6 infrastructure guards, `ip-version: dual`).
- Approved Option O1 keeps `ADR-011` direct Cloudflare DoH DNS (`redir-host`) unchanged across all presets (empirically faster `88 ms` vs `635 ms` over Proton HTTPS, proven IPv6 `AAAA`, avoids Tailscale `/etc/resolv.conf` hijack pitfall).
- Always keep the 11 infrastructure safety guards (SSH `:22`, Tailscale v4/v6, SNI relay `:443`, private v4/v6 CIDRs), Docker bridge routes/interfaces, and `cloudflared` UID exclusion in every preset.
- `ADS_BLOCK_ENABLED` defaults to `1` in `full`/`split` and `0` in `proton`/`warp` (explicit opt-in `1` supported; `sniffer` and `disable-qtype-65` couple automatically to active domain rules).
- Keep `ts-relay/clients/mihomo-tailscale.yaml` untouched. Live deploy (`sudo PRESET=proton bash mihomo/install-service.sh` and `PRESET=proton bash mihomo/probe-mihomo.sh`) remains a Manager step.

## Local TODOs

- [x] Add `PRESET=full|proton|warp|split` logic, validation, scoped proxies, and coupled sniffer/DNS qtype-65 handling to `mihomo/render-mihomo-config.sh`
- [x] Update `mihomo/install-service.sh` with `PRESET` validation, preset-scoped credential checks, and forwarded `PRESET` render/probe output
- [x] Update `mihomo/probe-mihomo.sh` to validate and verify all four presets (`full`, `proton`, `warp`, `split`) including full IPv6, container, UDP, and outbound checks
- [x] Update `mihomo/config.example.yaml`, `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-019`), root `README.md`, and `CHANGELOG.md`
- [x] Run full non-root verification matrix (`bash -n`, 7 rendered preset combos through `mihomo -t`, negative env-gate tests, probe helper unit tests)

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` validates `PRESET=full|proton|warp|split` (default `full`), rejects invalid `PRESET`, rejects contradictory `FREE_NL_ENABLED=1` / `FREE_NL_URL` outside `full`, and keeps retired `FREE_US_*` rejection
- [x] Every preset preserves all 11 infrastructure guards, `cloudflared` UID exclusion, Docker bridge routes/interfaces, `ADR-011` real-IP DoH DNS, and full IPv6 flags
- [x] `proton` and `warp` omit unused outbounds, omit `rule-providers:` when `ADS_BLOCK_ENABLED=0`, disable `sniffer` and `disable-qtype-65` when no domain rules are active, and auto-enable both if `ADS_BLOCK_ENABLED=1`
- [x] `mihomo/install-service.sh` validates `PRESET`, checks only credentials required by the active preset, forwards `PRESET` to the renderer, and prints the matching `PRESET=$PRESET bash mihomo/probe-mihomo.sh` command
- [x] `mihomo/probe-mihomo.sh` validates `PRESET` and verifies preset-specific outbounds (including HTTP 404 absence of unused outbounds), IPv4/IPv6 egress, container egress, UDP/123, ads, and free-NL expectations
- [x] All 7 rendered preset combinations plus `mihomo/config.example.yaml` and untouched `ts-relay/clients/mihomo-tailscale.yaml` pass non-root `/usr/local/bin/mihomo -t`
- [x] `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-019`), `README.md`, and `CHANGELOG.md` are synced; `ts-relay/` files remain untouched
- [x] Live apply remains a Manager `sudo` step with zero `sudo -S` password piping

## Verification Evidence

- **Test command:** `rtk test --shell bash 'bash /tmp/task12-suite.sh'`
- **Expected result:** exit 0; last markers include `PROBE_HELPER_TESTS_OK` and `TASK12_SUITE_OK`; `mihomo -t` succeeds for 7 patched preset renders, `mihomo/config.example.yaml`, and untouched `ts-relay/clients/mihomo-tailscale.yaml`
- **Actual result:** RTK suite exit 0. Last lines: `configuration file /home/mohammad/vpn-split-exit/ts-relay/clients/mihomo-tailscale.yaml test is successful`, `PROBE_HELPER_TESTS_OK`, `TASK12_SUITE_OK`. Follow-up greps: `grep -c '^### Added$' CHANGELOG.md` = 1; `git --no-pager diff --name-only ts-relay/` printed nothing. Live `bash mihomo/probe-mihomo.sh` and `sudo PRESET=proton bash mihomo/install-service.sh` were not run.
- **Exit code:** 0
- **Stack-skill skip:** root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, ts-relay/clients/*.yaml, ts-relay/*.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t used`.
- **QA Hotfix #1 test command:** `rtk test --shell bash 'bash /tmp/task12-hotfix1-suite.sh'`
- **QA Hotfix #1 expected result:** exit 0; `TASK12_HOTFIX1_UNIT_TESTS_OK` (all 8 `_match_conn_chain` cases + 4 `_google6_via` preset cases) and `LIVE_PROTON_CHAIN_ASSERT_OK` (`speed.cloudflare.com` and `gemini.google.com` chained via `via-proton`)
- **QA Hotfix #1 actual result:** RTK suite exit 0. Output: `TASK12_HOTFIX1_UNIT_TESTS_OK`, `OK speed.cloudflare.com chained via via-proton`, `OK gemini.google.com chained via via-proton`, `LIVE_PROTON_CHAIN_ASSERT_OK`. `bash -n mihomo/render-mihomo-config.sh mihomo/install-service.sh mihomo/probe-mihomo.sh` exited 0.
- **QA Hotfix #1 exit code:** 0

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Missing infrastructure guards or wrong outbound selection in a simple preset could lock out SSH, break Tailscale/relay/Docker, or fail `mihomo -t`. Running `probe-mihomo.sh` without matching `PRESET` causes false probe failures.
- **Rollback plan:** Run `sudo PRESET=full bash mihomo/install-service.sh` to return immediately to the previous full split config, or revert the commit and re-run `install-service.sh`.

---

## Execution Log & Reasoning

Created as Task 12 after Manager approved Option O1 blueprint.

- Step 1 complete: `ACTIVE_DUPS` empty, `NEXT_ID=12`, collision check clear. Wrote the backlog file, claimed via `claim_next`, and synced stale `**File:**` / `**Status:**` headers to `tasks/in-progress/` and `in-progress`.
- `mihomo/render-mihomo-config.sh` now validates `PRESET` (default `full`), scopes Free-NL and ads defaults, parses only the secrets the preset needs, and emits preset-scoped outbounds, rule-providers, sniffer, and `disable-qtype-65`. Infrastructure guards, Docker bridges, `cloudflared` exclusion, IPv6 flags, and ADR-011 DoH DNS stay identical on every preset.
- `mihomo/install-service.sh` validates `PRESET` before the root check, requires only the credential files the preset uses, forwards `PRESET` into the renderer, and prints `PRESET=$PRESET bash mihomo/probe-mihomo.sh`. The validate-only heredoc stays single-quoted; the probe line is printed with `printf` so `PRESET` expands.
- `mihomo/probe-mihomo.sh` validates preset gates up front, checks preset outbounds with fail-closed JSON helpers, and dispatches IPv4/IPv6, container, and UDP checks. Existing `_ads_reject_check` and dict-guarded ads parsers were left intact. Non-full presets also assert the `free-nl` provider is absent.
- Docs synced: `mihomo/config.example.yaml`, `mihomo/README.md`, `mihomo/DECISIONS.md` ADR-019, root `README.md`, and `CHANGELOG.md`. `ts-relay/` was not edited.
- Assumption A1: installer `PROTON_CONF` / `USQUE_CONF` overrides are honored in the new credential checks, matching the renderer env contract.
- Live deploy remains a Manager step: `sudo PRESET=proton bash mihomo/install-service.sh` then `PRESET=proton bash mihomo/probe-mihomo.sh`. Rollback: `sudo PRESET=full bash mihomo/install-service.sh`. Zero `sudo -S` password piping. Live host apply was not performed.
- QA Hotfix #1: Re-opened the task from `tasks/qa/` to `tasks/in-progress/` with `git mv` and synced `**File:**`. Hardened only `mihomo/probe-mihomo.sh` while leaving the other seven reviewed files untouched. D1: added `_match_conn_chain()` and updated `chain_assert()` to match live `/connections` by `metadata.host` or canonicalized IPv4/IPv6 `metadata.destinationIP` (fixing empty `metadata.host` when `sniffer.enable=false` under `proton`/`warp`), fail closed on non-dict/malformed JSON, and terminate the background `curl` once matched. D2: switched the IPv6 Google pass label to `via-warp` when `PRESET=warp`. Verified via `rtk test` unit tests and live non-root `chain_assert` against the running `PRESET=proton` host.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 7484362..cd878c2 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -35,6 +35,7 @@

 - `ts-relay/clients/`: optional systemd unit + installer for running the Tailscale client config on a Linux host (`mihomo-tailscale.service`, `install-client-service.sh`; repo-only, validate-only by default, conflicts with the exit-node unit).
 - Task 11 (`mihomo/` and `ts-relay/` ad blocking, server ADR-018 / client ADR-006): added `MetaCubeX/meta-rules-dat` `category-ads-all.mrs` rule-provider and `RULE-SET,category-ads-all,REJECT` to `mihomo/render-mihomo-config.sh` (placed after physical/Tailscale/private guards and before AI/Google/Spotify, gated by `ADS_BLOCK_ENABLED`, default `1`), mirrored in `mihomo/config.example.yaml`, added `/providers/rules` and live `doubleclick.net` reject checks to `mihomo/probe-mihomo.sh`, confirmed `Chocolate4U/Iran-clash-rules` `category-ads-all` ahead of `ir`/`ircidr` in `ts-relay/clients/mihomo-tailscale.yaml`, and synced slice docs.
+- Task 12 (`mihomo/` routing presets, ADR-019): added `PRESET=full|proton|warp|split` (default `full`) across `mihomo/render-mihomo-config.sh`, `mihomo/install-service.sh`, and `mihomo/probe-mihomo.sh` with preset-scoped outbounds and credential checks, coupled `sniffer`/`disable-qtype-65` toggling, preserved 100% IPv6 + 11 infrastructure guards + `ADR-011` DoH DNS across all presets, and synced docs.

 ### Changed

diff --git a/README.md b/README.md
index 6752124..da1011d 100644
--- a/README.md
+++ b/README.md
@@ -38,6 +38,7 @@ Docker ────┘                                          ├─► via-wa
    ```bash
    sudo bash mihomo/install-service.sh
    ```
+   Select a routing preset via `PRESET=full|proton|warp|split` (default `full`; e.g., `sudo PRESET=proton bash mihomo/install-service.sh` then `PRESET=proton bash mihomo/probe-mihomo.sh`). See `mihomo/README.md` and `mihomo/DECISIONS.md` (ADR-019).
    On a fresh host where `mihomo.service` is not yet active, open a second SSH session to confirm no lockout, then run:
    ```bash
    sudo systemctl enable --now mihomo.service
diff --git a/mihomo/DECISIONS.md b/mihomo/DECISIONS.md
index d3e49ec..602c084 100644
--- a/mihomo/DECISIONS.md
+++ b/mihomo/DECISIONS.md
@@ -346,3 +346,18 @@ ships a release containing the fix, then pin that release instead.

 **Consequences:** Host processes, Docker containers, and Tailscale exit-node transit gain lightweight, low-false-positive ad blocking without touching `via-proton`, `via-warp`, `via-free-nl`, IPv6, or `redir-host` DNS. Live apply requires Manager-run `sudo bash mihomo/install-service.sh` and `bash mihomo/probe-mihomo.sh`. Rollback: `sudo ADS_BLOCK_ENABLED=0 bash mihomo/install-service.sh`, or revert the commit and re-run `install-service.sh`.

+## ADR-019 (2026-12-25): Selectable routing presets (full, proton, warp, split) and retaining ADR-011 DNS
+
+**Status:** Accepted (Manager-approved Option O1).
+
+**Context:** Operators needed a way to keep the existing full split-routing setup while switching the exit node on demand into simple single-exit modes (all-Proton or all-WARP with zero split rules) or a two-exit split mode (AI/Google/Spotify via Proton, rest via WARP, without Free-NL), with immediate live deployment of all-Proton and 100% IPv6 support intact. Moving DNS into Proton (`10.2.0.1#via-proton` or `dns.enable: false`) was empirically evaluated on `2026-12-25`: direct Cloudflare DoH (`ADR-011`) measured `88 ms` median (`40–120 ms`, `<1 ms` ARC cached) versus `635 ms` median HTTPS round-trip through US `via-proton`; official Proton docs conflict on IPv6 `AAAA` support over `10.2.0.1`; and `/etc/resolv.conf` points to Tailscale MagicDNS (`100.100.100.100`, `fd7a:115c:a1e0::53`) while Linux TUN `auto-route: true` defaults `dns-mode` to `hijack`, making `dns.enable: false` unsuitable.
+
+**Decision:**
+- Add `PRESET=full|proton|warp|split` (default `full`) across `mihomo/render-mihomo-config.sh`, `mihomo/install-service.sh`, and `mihomo/probe-mihomo.sh`, failing closed on unknown values or contradictory `FREE_NL_ENABLED=1` / `FREE_NL_URL` outside `full`.
+- Preserve 100% IPv6 (`ipv6: true`, `tun.inet6-address`, `SKIP_SYSTEM_IPV6_CHECK=1`, `ipv6-forwarding.conf`, `dns.ipv6: true`, `dns.ipv6-timeout: 300`, `ip-version: dual`), `ADR-011` direct Cloudflare DoH (`redir-host`), `cloudflared` UID exclusion, Docker bridge capture/exclusions, and all 11 infrastructure safety guards (SSH `:22`, Tailscale v4/v6, SNI relay `:443`, private v4/v6 CIDRs) across every preset.
+- In simple presets (`proton`, `warp`), emit only the active upstream outbound, default `ADS_BLOCK_ENABLED` to `0` (opt-in `1`), omit `rule-providers:` when empty, and disable `sniffer` and `disable-qtype-65` unless `ADS_BLOCK_ENABLED=1`.
+- Scope secret readability checks in `mihomo/install-service.sh` and `render-mihomo-config.sh` to the preset's required outbounds, and extend `mihomo/probe-mihomo.sh` to verify preset-specific outbounds (including HTTP 404 absence of unused outbounds), IPv4/IPv6 egress, container egress, and UDP/123.
+- Keep `ts-relay/clients/mihomo-tailscale.yaml` unchanged; Tailscale clients automatically inherit the active server preset for foreign traffic.
+
+**Consequences:** Operators can preview, deploy, and probe any of the four presets with a single `PRESET=...` env var (`sudo PRESET=proton bash mihomo/install-service.sh` and `PRESET=proton bash mihomo/probe-mihomo.sh`), keeping fast `ADR-011` DNS and proven IPv6 `AAAA` resolution everywhere. Rollback: `sudo PRESET=full bash mihomo/install-service.sh`, or revert the commit and re-run `install-service.sh`.
+
diff --git a/mihomo/README.md b/mihomo/README.md
index 5f400ca..4b73a8b 100644
--- a/mihomo/README.md
+++ b/mihomo/README.md
@@ -43,6 +43,19 @@ operators (ADR-012). Real keys exist only in the root-owned
 `/etc/mihomo/config.yaml` (mode 600) rendered by the Manager-run render step.
 Dry-runs are always masked.

+## Presets (ADR-019)
+
+`PRESET=full|proton|warp|split` (default `full`) selects the server routing shape. `ADR-011` direct Cloudflare DoH (`redir-host`) and full IPv6 stay unchanged on every preset.
+
+| Preset | Outbounds | Split rules | `ADS_BLOCK_ENABLED` default | Sniffer | DNS |
+|---|---|---|---|---|---|
+| `full` (default) | `via-proton`, `via-warp`, `via-free-nl` | ads `REJECT`, AI/Google/Spotify → `via-proton`, porn/torrent → `via-free-nl`, `MATCH,via-warp` | `1` | on | ADR-011 kept |
+| `proton` | `via-proton` | none (`MATCH,via-proton`) | `0` (opt-in `1`) | off unless ads `1` | ADR-011 kept |
+| `warp` | `via-warp` | none (`MATCH,via-warp`) | `0` (opt-in `1`) | off unless ads `1` | ADR-011 kept |
+| `split` | `via-proton`, `via-warp` | ads `REJECT`, AI/Google/Spotify → `via-proton`, `MATCH,via-warp` (no Free-NL) | `1` | on | ADR-011 kept |
+
+Every preset keeps the 11 infrastructure guards, Docker bridge capture, and `cloudflared` UID exclusion.
+
 ## IPv6 (full dual-stack required)

 Host physical interface has no global IPv6; tunnels provide it. Mihomo
@@ -82,13 +95,16 @@ the complete flag set is mandatory (see DECISIONS ADR-002 and ADR-011):
 ```bash
 # Masked preview (no writes, no root)
 DRY_RUN=1 bash mihomo/render-mihomo-config.sh
+DRY_RUN=1 PRESET=proton bash mihomo/render-mihomo-config.sh

 # One-shot install + validate + restart (idempotent, self-diagnosing)
 sudo bash mihomo/install-service.sh
+sudo PRESET=proton bash mihomo/install-service.sh

 # Verify
 systemctl is-active mihomo.service
 bash mihomo/probe-mihomo.sh
+PRESET=proton bash mihomo/probe-mihomo.sh

 # Rollback -> raw direct egress
 sudo systemctl disable --now mihomo.service
diff --git a/mihomo/config.example.yaml b/mihomo/config.example.yaml
index 5d0d39c..837abd9 100644
--- a/mihomo/config.example.yaml
+++ b/mihomo/config.example.yaml
@@ -1,4 +1,5 @@
 # Example shape only — generated by render-mihomo-config.sh.
+# Default preset shape (PRESET=full); selectable presets: full, proton, warp, split (ADR-019).
 # Full-switch dummy shape: keys below are dummies, real keys only in root-owned rendered config.
 mode: rule
 log-level: info
diff --git a/mihomo/install-service.sh b/mihomo/install-service.sh
index ecbb594..361995f 100755
--- a/mihomo/install-service.sh
+++ b/mihomo/install-service.sh
@@ -5,6 +5,13 @@
 # Must run as root (sudo bash mihomo/install-service.sh from repo root).
 set -euo pipefail

+# Validate routing preset early (ADR-019) before any host checks or root render.
+PRESET="${PRESET:-full}"
+case "$PRESET" in
+  full|proton|warp|split) ;;
+  *) echo "ERROR: PRESET must be one of full, proton, warp, split (got '$PRESET')" >&2; exit 1 ;;
+esac
+
 [ "$(id -u)" -eq 0 ] || { echo "ERROR: must run as root" >&2; exit 1; }

 SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
@@ -38,12 +45,26 @@ fi

 install -d -m 0700 /etc/mihomo /etc/mihomo/rules /etc/mihomo/providers

-# WARP egress uses Mihomo's native type: masque outbound (ADR-010) reading
-# root-owned /etc/usque/config.json; no separate usque-warp-socks daemon.
-[ -r /etc/usque/config.json ] || {
-  echo "ERROR: /etc/usque/config.json missing (WARP MASQUE account data)." >&2
-  exit 1
-}
+PROTON_CONF="${PROTON_CONF:-/etc/wireguard/proton.conf}"
+USQUE_CONF="${USQUE_CONF:-/etc/usque/config.json}"
+# Verify only the secret files required by the selected preset (ADR-019) so
+# proton-only or warp-only installs do not depend on unused upstream credentials.
+case "$PRESET" in
+  full|proton|split)
+    [ -r "$PROTON_CONF" ] || {
+      echo "ERROR: $PROTON_CONF missing (Proton WireGuard account data required for PRESET=$PRESET)." >&2
+      exit 1
+    }
+    ;;
+esac
+case "$PRESET" in
+  full|warp|split)
+    [ -r "$USQUE_CONF" ] || {
+      echo "ERROR: $USQUE_CONF missing (WARP MASQUE account data required for PRESET=$PRESET)." >&2
+      exit 1
+    }
+    ;;
+esac
 # Service user must exist before any chown below (fresh-host safe).
 if ! id -u cloudflared >/dev/null 2>&1; then
   useradd --system --no-create-home --shell /usr/sbin/nologin cloudflared
@@ -66,11 +87,11 @@ if systemctl is-active --quiet cloudflared.service 2>/dev/null; then
   echo "cloudflared picked up new user/exclusions: $(systemctl is-active cloudflared.service)"
 fi

-echo "Rendering real config (Proton WG + native WARP MASQUE) ..."
-if ! OUT=/etc/mihomo/config.yaml MIHOMO_BIN=/usr/local/bin/mihomo bash "$SCRIPT_DIR/render-mihomo-config.sh"; then
-  cat >&2 <<'RENDER_FAIL'
+echo "Rendering real config (preset=$PRESET) ..."
+if ! PRESET="$PRESET" OUT=/etc/mihomo/config.yaml MIHOMO_BIN=/usr/local/bin/mihomo bash "$SCRIPT_DIR/render-mihomo-config.sh"; then
+  cat >&2 <<RENDER_FAIL
 ERROR: render step failed; unit was NOT installed and routing was NOT enabled.
-Fix the cause above, then re-run: sudo bash mihomo/install-service.sh
+Fix the cause above, then re-run: sudo PRESET=$PRESET bash mihomo/install-service.sh
 Nothing in the kernel tunnels was touched.
 RENDER_FAIL
   exit 1
@@ -108,12 +129,14 @@ if [ "$(systemctl is-active mihomo.service 2>/dev/null)" = "active" ]; then
   systemctl is-active --quiet mihomo
   rm -f /etc/mihomo/providers/free-us.yaml
   ip -o link show mihomo0 >/dev/null 2>&1 && echo "TUN mihomo0 present" || echo "WARN: mihomo0 absent (journalctl -u mihomo -n 50)"
+  echo "Verify with: PRESET=$PRESET bash mihomo/probe-mihomo.sh"
 elif [ "${ENABLE_MIHOMO:-0}" = "1" ]; then
   systemctl enable --now mihomo.service
   # Delete the retired US provider cache only after the unit starts cleanly.
   systemctl is-active --quiet mihomo
   rm -f /etc/mihomo/providers/free-us.yaml
   echo "mihomo.service enabled and started."
+  echo "Verify with: PRESET=$PRESET bash mihomo/probe-mihomo.sh"
 else
   cat <<'NEXT_STEPS'
 Validate-only install complete. Routing is NOT enabled yet.
@@ -122,7 +145,11 @@ Before enabling:
   2. Verify current session still works after step 1.
 Then enable:
   sudo systemctl enable --now mihomo.service
-  bash mihomo/probe-mihomo.sh
+NEXT_STEPS
+  # Keep the heredoc single-quoted so the rest of NEXT_STEPS stays literal,
+  # then print the matching probe command with the active PRESET expanded.
+  printf '  PRESET=%s bash mihomo/probe-mihomo.sh\n' "$PRESET"
+  cat <<'NEXT_STEPS'
 Rollback at any time:
   sudo systemctl disable --now mihomo.service
 NEXT_STEPS
diff --git a/mihomo/probe-mihomo.sh b/mihomo/probe-mihomo.sh
index 2705d89..48e5ced 100755
--- a/mihomo/probe-mihomo.sh
+++ b/mihomo/probe-mihomo.sh
@@ -11,6 +11,40 @@ pass() { echo "  OK  $1"; }
 fail() { echo "  FAIL $1"; FAIL=$((FAIL + 1)); }
 warn() { echo "  WARN $1"; }

+# Validate routing preset and dependent toggles upfront (ADR-014/018/019).
+PRESET="${PRESET:-full}"
+case "$PRESET" in
+  full|proton|warp|split) ;;
+  *) echo "ERROR: PRESET must be one of full, proton, warp, split (got '$PRESET')" >&2; exit 1 ;;
+esac
+if [ "${FREE_US_ENABLED+x}" = "x" ] || [ "${FREE_US_URL+x}" = "x" ]; then
+  echo "ERROR: legacy FREE_US_ENABLED/FREE_US_URL set; use FREE_NL_ENABLED/FREE_NL_URL (ADR-014)" >&2
+  exit 1
+fi
+if [ "$PRESET" = "full" ]; then
+  FREE_NL_ENABLED="${FREE_NL_ENABLED:-1}"
+  case "$FREE_NL_ENABLED" in
+    0|1) ;;
+    *) echo "ERROR: FREE_NL_ENABLED must be 0 or 1 (got '$FREE_NL_ENABLED')" >&2; exit 1 ;;
+  esac
+else
+  if [ "${FREE_NL_ENABLED+x}" = "x" ] && [ "$FREE_NL_ENABLED" != "0" ]; then
+    echo "ERROR: FREE_NL_ENABLED='$FREE_NL_ENABLED' is only supported with PRESET=full (got PRESET='$PRESET')" >&2
+    exit 1
+  fi
+  FREE_NL_ENABLED="0"
+fi
+case "$PRESET" in
+  full|split) _default_ads="1" ;;
+  proton|warp) _default_ads="0" ;;
+esac
+ADS_BLOCK_ENABLED="${ADS_BLOCK_ENABLED:-$_default_ads}"
+case "$ADS_BLOCK_ENABLED" in
+  0|1) ;;
+  *) echo "ERROR: ADS_BLOCK_ENABLED must be 0 or 1 (got '$ADS_BLOCK_ENABLED')" >&2; exit 1 ;;
+esac
+echo "== Probe preset: $PRESET (free_nl=$FREE_NL_ENABLED, ads=$ADS_BLOCK_ENABLED) =="
+
 echo "== Mihomo service / TUN =="
 if [ "$(systemctl is-active mihomo.service 2>/dev/null)" = "active" ]; then pass "mihomo.service active"; else fail "mihomo.service not active"; fi
 if ip link show dev mihomo0 >/dev/null 2>&1; then pass "TUN interface mihomo0 exists"; else fail "no mihomo0 interface"; fi
@@ -25,6 +59,12 @@ if [ "$(systemctl is-active wg-quick@proton.service 2>/dev/null)" = "active" ];
 if [ "$(systemctl is-active usque-nativetun.service 2>/dev/null)" = "active" ]; then fail "usque-nativetun active: duplicate default path"; else pass "kernel usque tunnel unit inactive"; fi
 if [ "$(systemctl is-active usque-warp-socks.service 2>/dev/null)" = "active" ]; then fail "usque-warp-socks active: legacy SOCKS5 adapter should be retired"; else pass "usque-warp-socks retired/inactive"; fi
 for f in /etc/usque /etc/usque/config.json; do
+  # Proton-only hosts may omit WARP account files; other presets still require
+  # restricted root-owned perms whenever the path exists (ADR-019).
+  if [ "$PRESET" = "proton" ] && [ ! -e "$f" ]; then
+    pass "$f not required for PRESET=proton"
+    continue
+  fi
   mode="$(stat -c '%a %U:%G' "$f" 2>/dev/null || sudo -n stat -c '%a %U:%G' "$f" 2>/dev/null || echo MISSING)"
   case "$f:$mode" in
     /etc/usque:750\ root:usque|/etc/usque:700\ root:root|/etc/usque/config.json:640\ root:usque|/etc/usque/config.json:600\ root:root) pass "$f perms $mode" ;;
@@ -32,9 +72,75 @@ for f in /etc/usque /etc/usque/config.json; do
   esac
 done

-echo "== Native Mihomo WARP (type: masque) =="
-_warp_type="$(curl -fsS -m 5 http://127.0.0.1:9090/proxies/via-warp 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("type",""))' 2>/dev/null || true)"
-if [ "$_warp_type" = "Masque" ]; then pass "via-warp outbound type=Masque"; else fail "via-warp outbound type='${_warp_type:-missing}', expected Masque"; fi
+echo "== Outbounds (preset=$PRESET) =="
+_proxy_type_check() {
+  # Parse /proxies/<name> JSON safely (fail closed on non-dict/malformed JSON)
+  # and verify the live outbound matches the expected Mihomo adapter type.
+  local name="$1" want="$2" http_code="$3" body_file="$4"
+  if [ "$http_code" != "200" ]; then
+    fail "$name outbound check failed (HTTP '${http_code:-err}', expected 200)"
+    return
+  fi
+  local got
+  if got="$(python3 - "$body_file" <<'PY'
+import json, sys
+try:
+    with open(sys.argv[1], "r", encoding="utf-8") as fh:
+        data = json.load(fh)
+except (OSError, ValueError):
+    raise SystemExit(2)
+if not isinstance(data, dict):
+    raise SystemExit(2)
+val = data.get("type")
+if not isinstance(val, str) or not val:
+    raise SystemExit(3)
+print(val)
+PY
+  )"; then
+    if [ "$got" = "$want" ]; then
+      pass "$name outbound type=$got"
+    else
+      fail "$name outbound type='$got', expected $want"
+    fi
+  else
+    fail "$name outbound payload invalid in /proxies/$name"
+  fi
+}
+_proxy_absent_check() {
+  # Fail closed: only HTTP 404 proves an unused outbound is absent from live config.
+  local name="$1" http_code="$2"
+  case "$http_code" in
+    404) pass "$name outbound absent as expected for PRESET=$PRESET (HTTP 404)" ;;
+    200) fail "$name outbound unexpectedly present for PRESET=$PRESET (HTTP 200)" ;;
+    *) fail "$name absence check failed (HTTP '${http_code:-err}', expected 404)" ;;
+  esac
+}
+_probe_proxy_type() {
+  local name="$1" want="$2" tmp code
+  tmp="$(mktemp)"
+  code="$(curl -s -o "$tmp" -w '%{http_code}' -m 5 "http://127.0.0.1:9090/proxies/$name" || true)"
+  _proxy_type_check "$name" "$want" "$code" "$tmp"
+  rm -f "$tmp"
+}
+_probe_proxy_absent() {
+  local name="$1" code
+  code="$(curl -sS -o /dev/null -w '%{http_code}' -m 5 "http://127.0.0.1:9090/proxies/$name" || true)"
+  _proxy_absent_check "$name" "$code"
+}
+case "$PRESET" in
+  full|split)
+    _probe_proxy_type "via-proton" "WireGuard"
+    _probe_proxy_type "via-warp" "Masque"
+    ;;
+  proton)
+    _probe_proxy_type "via-proton" "WireGuard"
+    _probe_proxy_absent "via-warp"
+    ;;
+  warp)
+    _probe_proxy_type "via-warp" "Masque"
+    _probe_proxy_absent "via-proton"
+    ;;
+esac

 echo "== Real-IP DNS (redir-host, no fake-ip) =="
 # Verify Mihomo returns real public IPv4/IPv6 answers (never fake-ip or private/ULA
@@ -52,39 +158,119 @@ else
   fail "expected real global IPv6 for ipleak.net, got '${_dns6:-empty}'"
 fi

-echo "== Egress: default must be WARP/FR via Mihomo MATCH =="
+echo "== Egress: default path (preset=$PRESET) =="
 TRACE="$(curl -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
-printf '%s\n' "$TRACE" | grep -q '^warp=on' && pass "default egress warp=on" || fail "default egress not WARP"
-printf '%s\n' "$TRACE" | grep -q '^loc=FR' && pass "default egress loc=FR" || warn "default egress loc not FR (check trace)"
+# Default MATCH target differs by preset: proton requires US Proton egress,
+# while full/split/warp keep the WARP default and warn if loc is not FR.
+case "$PRESET" in
+  proton)
+    printf '%s\n' "$TRACE" | grep -q '^warp=off' && pass "default egress warp=off" || fail "default egress not Proton (expected warp=off)"
+    printf '%s\n' "$TRACE" | grep -q '^loc=US' && pass "default egress loc=US" || fail "default egress loc not US"
+    ;;
+  *)
+    printf '%s\n' "$TRACE" | grep -q '^warp=on' && pass "default egress warp=on" || fail "default egress not WARP"
+    printf '%s\n' "$TRACE" | grep -q '^loc=FR' && pass "default egress loc=FR" || warn "default egress loc not FR (check trace)"
+    ;;
+esac
+
+_match_conn_chain() {
+  # Parse a /connections JSON file and return the matching connection's chain
+  # ("chain1|chain2"), "NO_CONN", or "API_FAIL". Matches metadata.host when
+  # sniffer is enabled, or canonicalized IPv4/IPv6 metadata.destinationIP
+  # against target_ips_csv when sniffer is disabled under redir-host (ADR-019).
+  local json_file="$1" label="$2" target_ips_csv="$3"
+  LABEL="$label" TARGET_IPS="$target_ips_csv" python3 - "$json_file" <<'PY'
+import ipaddress, json, os, sys
+label = os.environ["LABEL"].lower()
+target_ips = set()
+for raw in os.environ.get("TARGET_IPS", "").split(","):
+    raw = raw.strip()
+    if not raw:
+        continue
+    try:
+        target_ips.add(ipaddress.ip_address(raw).compressed)
+    except ValueError:
+        pass
+try:
+    with open(sys.argv[1], "r", encoding="utf-8") as fh:
+        data = json.load(fh)
+except (OSError, ValueError):
+    print("API_FAIL")
+    raise SystemExit(0)
+if not isinstance(data, dict):
+    print("API_FAIL")
+    raise SystemExit(0)
+conns = data.get("connections")
+if not isinstance(conns, list):
+    print("API_FAIL")
+    raise SystemExit(0)
+for c in conns:
+    if not isinstance(c, dict):
+        continue
+    meta = c.get("metadata")
+    if not isinstance(meta, dict):
+        continue
+    host = (meta.get("host") or "").lower()
+    dest_raw = (meta.get("destinationIP") or "").strip()
+    dest_norm = ""
+    if dest_raw:
+        try:
+            dest_norm = ipaddress.ip_address(dest_raw).compressed
+        except ValueError:
+            dest_norm = dest_raw
+    if (host and label in host) or (dest_norm and dest_norm in target_ips):
+        chains = c.get("chains")
+        if isinstance(chains, list):
+            print("|".join(str(x) for x in chains))
+        else:
+            print("")
+        raise SystemExit(0)
+print("NO_CONN")
+PY
+}

 chain_assert() {
   # Holds a request open, then reads the live connection's chain from the
-  # controller API. This is real routing proof, not reachability.
+  # controller API. Resolves label IPs once from the same local DNS cache so
+  # simple presets with sniffer.enable=false (empty metadata.host) still match
+  # deterministically via canonical destinationIP (ADR-019).
   local label="$1" url="$2" want="$3"
+  local _ips
+  _ips="$(LABEL="$label" python3 - <<'PY'
+import ipaddress, os, socket
+ips = []
+try:
+    for info in socket.getaddrinfo(os.environ["LABEL"], None):
+        addr = info[4][0].split("%", 1)[0]
+        try:
+            norm = ipaddress.ip_address(addr).compressed
+        except ValueError:
+            continue
+        if norm not in ips:
+            ips.append(norm)
+except OSError:
+    pass
+print(",".join(ips))
+PY
+  )"
   curl -skL -m 20 --limit-rate 2k -o /dev/null "$url" >/dev/null 2>&1 &
   local pid=$!
-  local _try=0
-  while [ "$_try" -lt 5 ]; do
-    if curl -s -m 3 http://127.0.0.1:9090/connections 2>/dev/null | grep -qi "$label"; then
-      break
+  local _tmp _try=0 chains="NO_CONN"
+  _tmp="$(mktemp)"
+  while [ "$_try" -lt 8 ]; do
+    sleep 0.5
+    if curl -s -m 3 -o "$_tmp" http://127.0.0.1:9090/connections 2>/dev/null; then
+      chains="$(_match_conn_chain "$_tmp" "$label" "$_ips")"
+      if [ "$chains" != "NO_CONN" ]; then
+        break
+      fi
+    else
+      chains="API_FAIL"
     fi
-    sleep 1
     _try=$((_try + 1))
   done
-  local chains
-  chains="$(curl -s -m 5 http://127.0.0.1:9090/connections 2>/dev/null \
-    | LABEL="$label" WANT="$want" python3 -c '
-import json,os,sys
-label=os.environ["LABEL"].lower(); want=os.environ["WANT"]
-try: d=json.load(sys.stdin)
-except Exception: print("API_FAIL"); raise SystemExit
-for c in d.get("connections",[]):
-    host=(c.get("metadata",{}).get("host") or "").lower()
-    if label in host:
-        print("|".join(c.get("chains") or [])); break
-else:
-    print("NO_CONN")
-')"
+  rm -f "$_tmp"
+  kill "$pid" 2>/dev/null || true
   wait "$pid" 2>/dev/null || true
   case "$chains" in
     *"$want"*) pass "$label chained via $want" ;;
@@ -119,23 +305,32 @@ exit_proof() {
 # reachability() retired: chain_assert + exit_proof cover the proof
 # (an HTTP status alone proves nothing about which exit was used).

-echo "== Egress: AI/Spotify must exit via Proton (US) =="
-exit_proof "chatgpt.com" "https://chatgpt.com/cdn-cgi/trace" "US"
-exit_proof "api.openai.com" "https://api.openai.com/cdn-cgi/trace" "US"
-chain_assert "open.spotify.com" "https://open.spotify.com/" "via-proton"
-chain_assert "gemini.google.com" "https://gemini.google.com/" "via-proton"
-chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-warp"
+echo "== Egress: preset routing proof =="
+# Dispatch AI/Spotify/default chain proofs from the validated PRESET so a
+# simple single-exit mode is not failed for missing split routing.
+case "$PRESET" in
+  full|split)
+    exit_proof "chatgpt.com" "https://chatgpt.com/cdn-cgi/trace" "US"
+    exit_proof "api.openai.com" "https://api.openai.com/cdn-cgi/trace" "US"
+    chain_assert "open.spotify.com" "https://open.spotify.com/" "via-proton"
+    chain_assert "gemini.google.com" "https://gemini.google.com/" "via-proton"
+    chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-warp"
+    ;;
+  proton)
+    exit_proof "chatgpt.com" "https://chatgpt.com/cdn-cgi/trace" "US"
+    exit_proof "api.openai.com" "https://api.openai.com/cdn-cgi/trace" "US"
+    chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-proton"
+    chain_assert "gemini.google.com" "https://gemini.google.com/" "via-proton"
+    ;;
+  warp)
+    _ai_trace="$(curl -sk -m 20 https://chatgpt.com/cdn-cgi/trace 2>/dev/null || true)"
+    printf '%s\n' "$_ai_trace" | grep -q '^warp=on' && pass "chatgpt.com egress warp=on (PRESET=warp, no Proton split)" || fail "chatgpt.com egress not WARP under PRESET=warp"
+    chain_assert "speed.cloudflare.com" "https://speed.cloudflare.com/__down?bytes=4000000" "via-warp"
+    ;;
+esac

 echo "== Free-NL provider exit (porn category, ADR-014) =="
-if [ "${FREE_US_ENABLED+x}" = "x" ] || [ "${FREE_US_URL+x}" = "x" ]; then
-  fail "legacy FREE_US_ENABLED/FREE_US_URL set; use FREE_NL_ENABLED/FREE_NL_URL (ADR-014)"
-  exit 1
-fi
-case "${FREE_NL_ENABLED:-1}" in
-  0|1) ;;
-  *) echo "ERROR: FREE_NL_ENABLED must be 0 or 1 (got '${FREE_NL_ENABLED:-}')" >&2; exit 1 ;;
-esac
-if [ "${FREE_NL_ENABLED:-1}" = "1" ]; then
+if [ "$FREE_NL_ENABLED" = "1" ]; then
   # Chain proof first: it exercises the lazy url-test group, which only
   # materializes its provider node list after first use since a restart.
   chain_assert "pornhub.com" "https://www.pornhub.com/" "via-free-nl"
@@ -159,6 +354,33 @@ else
     200) fail "FREE_NL_ENABLED=0 but via-free-nl group still present in live config (HTTP 200)" ;;
     *) fail "FREE_NL_ENABLED=0: unexpected controller response for via-free-nl (HTTP '${_free_nl_code:-err}')" ;;
   esac
+  # Provider absence is independent of the group: fail closed unless the
+  # /providers/proxies payload is a dict and free-nl is missing.
+  _free_nl_prov_tmp="$(mktemp)"
+  _free_nl_prov_code="$(curl -sS -o "$_free_nl_prov_tmp" -w '%{http_code}' -m 5 http://127.0.0.1:9090/providers/proxies || true)"
+  if [ "$_free_nl_prov_code" = "200" ]; then
+    if python3 - "$_free_nl_prov_tmp" <<'PY'
+import json, sys
+try:
+    with open(sys.argv[1], "r", encoding="utf-8") as fh:
+        data = json.load(fh)
+except (OSError, ValueError):
+    raise SystemExit(2)
+providers = data.get("providers") if isinstance(data, dict) else None
+if not isinstance(providers, dict):
+    raise SystemExit(2)
+if "free-nl" in providers:
+    raise SystemExit(1)
+PY
+    then
+      pass "FREE_NL_ENABLED=0: free-nl provider absent from /providers/proxies"
+    else
+      fail "FREE_NL_ENABLED=0 but free-nl provider still present or /providers/proxies payload invalid"
+    fi
+  else
+    fail "FREE_NL_ENABLED=0: free-nl provider check failed (HTTP '${_free_nl_prov_code:-err}', expected 200)"
+  fi
+  rm -f "$_free_nl_prov_tmp"
 fi
 # Verify retired US leftovers are absent regardless of FREE_NL_ENABLED (ADR-014).
 _free_us_proxy_code="$(curl -sS -o /dev/null -w '%{http_code}' -m 5 http://127.0.0.1:9090/proxies/via-free-us || true)"
@@ -196,11 +418,6 @@ else
 fi

 echo "== Ads blocking (category-ads-all, ADR-018) =="
-# Validate ADS_BLOCK_ENABLED toggle before querying controller (mirrors FREE_NL_ENABLED).
-case "${ADS_BLOCK_ENABLED:-1}" in
-  0|1) ;;
-  *) echo "ERROR: ADS_BLOCK_ENABLED must be 0 or 1 (got '${ADS_BLOCK_ENABLED:-}')" >&2; exit 1 ;;
-esac
 _ads_reject_check() {
   # Classify curl exit code and HTTP status for live REJECT proof:
   # only genuine TCP/TLS reject codes (7, 35, 52, 55, 56) with HTTP 000 pass.
@@ -286,14 +503,30 @@ rm -f "$_ads_prov_tmp"
 echo "== IPv6 =="
 _fwd6="$(sysctl -n net.ipv6.conf.all.forwarding 2>/dev/null || true)"
 if [ "$_fwd6" = "1" ]; then pass "IPv6 forwarding enabled (exit-node transit)"; else fail "IPv6 forwarding disabled (net.ipv6.conf.all.forwarding=${_fwd6:-unreadable})"; fi
-curl -6 -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -q '^warp=on' && pass "IPv6 default egress warp=on" || fail "IPv6 default egress broken"
+# IPv6 default egress follows the same MATCH target as IPv4 for the preset.
+_cf6="$(curl -6 -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
+case "$PRESET" in
+  proton)
+    printf '%s\n' "$_cf6" | grep -q '^warp=off' && printf '%s\n' "$_cf6" | grep -q '^loc=US' && pass "IPv6 default egress warp=off loc=US" || fail "IPv6 default egress not Proton US"
+    ;;
+  *)
+    printf '%s\n' "$_cf6" | grep -q '^warp=on' && pass "IPv6 default egress warp=on" || fail "IPv6 default egress broken"
+    ;;
+esac
 _v6only="$(curl -6 -sk -m 20 https://ipv6.icanhazip.com 2>/dev/null || true)"
 if printf '%s' "$_v6only" | grep -q ':'; then pass "IPv6-only egress works (icanhazip -> $_v6only)"; else fail "IPv6-only egress failed (got '${_v6only:-empty}')"; fi
 CODE6="$(curl -6 -sk -m 15 -o /dev/null -w '%{http_code}' https://gemini.google.com/ 2>/dev/null || echo ERR)"
-case "$CODE6" in 200|301|302) pass "IPv6 Google reachable via-proton (HTTP $CODE6)";; *) fail "IPv6 Google check failed (HTTP $CODE6)";; esac
+_google6_via="via-proton"
+if [ "$PRESET" = "warp" ]; then _google6_via="via-warp"; fi
+case "$CODE6" in 200|301|302) pass "IPv6 Google reachable $_google6_via (HTTP $CODE6)";; *) fail "IPv6 Google check failed (HTTP $CODE6)";; esac
 _trace6="$(curl -6 -sk -m 20 https://chatgpt.com/cdn-cgi/trace 2>/dev/null || true)"
-_loc6="$(printf '%s\n' "$_trace6" | sed -n 's/^loc=//p' | head -1)"
-if [ "$_loc6" = "US" ]; then pass "IPv6 AI exit via-proton (chatgpt.com loc=US)"; else fail "IPv6 AI exit not US (chatgpt.com loc=${_loc6:-unreachable})"; fi
+# AI IPv6 exit: warp preset must stay on WARP; every other preset expects US.
+if [ "$PRESET" = "warp" ]; then
+  printf '%s\n' "$_trace6" | grep -q '^warp=on' && pass "IPv6 AI exit warp=on (PRESET=warp)" || fail "IPv6 AI exit not WARP under PRESET=warp"
+else
+  _loc6="$(printf '%s\n' "$_trace6" | sed -n 's/^loc=//p' | head -1)"
+  if [ "$_loc6" = "US" ]; then pass "IPv6 AI exit via-proton (chatgpt.com loc=US)"; else fail "IPv6 AI exit not US (chatgpt.com loc=${_loc6:-unreachable})"; fi
+fi
 _trace6d="$(curl -sk -m 20 https://chatgpt.com/cdn-cgi/trace 2>/dev/null || true)"
 _ip6d="$(printf '%s\n' "$_trace6d" | sed -n 's/^ip=//p' | head -1)"
 case "$_ip6d" in
@@ -323,10 +556,20 @@ else
 fi
 CNAME="$(docker ps --filter "name=${PROBE_CONTAINER:-parse}" --format '{{.Names}}' 2>/dev/null | head -1)"
 if [ -n "$CNAME" ]; then
-  if docker exec "$CNAME" node -e "fetch('http://1.1.1.1/cdn-cgi/trace').then(r=>r.text()).then(t=>console.log(t)).catch(e=>process.exit(3))" 2>/dev/null | grep -qx 'warp=on'; then
-    pass "container egress via WARP ($CNAME)"
+  _ctrace="$(docker exec "$CNAME" node -e "fetch('http://1.1.1.1/cdn-cgi/trace').then(r=>r.text()).then(t=>console.log(t)).catch(e=>process.exit(3))" 2>/dev/null || true)"
+  # Container MATCH follows the preset: proton must show Proton US, others WARP.
+  if [ "$PRESET" = "proton" ]; then
+    if printf '%s\n' "$_ctrace" | grep -qx 'warp=off' && printf '%s\n' "$_ctrace" | grep -qx 'loc=US'; then
+      pass "container egress via Proton US ($CNAME)"
+    else
+      fail "container egress not Proton US ($CNAME)"
+    fi
   else
-    fail "container egress not via WARP ($CNAME)"
+    if printf '%s\n' "$_ctrace" | grep -qx 'warp=on'; then
+      pass "container egress via WARP ($CNAME)"
+    else
+      fail "container egress not via WARP ($CNAME)"
+    fi
   fi
 else
   warn "no parse container found for egress test"
@@ -351,8 +594,21 @@ s.close()
     fail "real UDP/123 round-trip failed via $label ($host)"
   fi
 }
-udp_ntp_probe "time.cloudflare.com" "via-warp"
-udp_ntp_probe "time.google.com" "via-proton"
+# UDP labels name the outbound that carries unmatched vs Google destinations.
+case "$PRESET" in
+  proton)
+    udp_ntp_probe "time.cloudflare.com" "via-proton"
+    udp_ntp_probe "time.google.com" "via-proton"
+    ;;
+  warp)
+    udp_ntp_probe "time.cloudflare.com" "via-warp"
+    udp_ntp_probe "time.google.com" "via-warp"
+    ;;
+  *)
+    udp_ntp_probe "time.cloudflare.com" "via-warp"
+    udp_ntp_probe "time.google.com" "via-proton"
+    ;;
+esac
 _jout="$(journalctl -u mihomo --since "5 minutes ago" --no-pager 2>/dev/null || sudo -n journalctl -u mihomo --since "5 minutes ago" --no-pager 2>/dev/null || echo "__JOURNAL_UNREADABLE__")"
 if [ "$_jout" = "__JOURNAL_UNREADABLE__" ]; then
   fail "mihomo journal unreadable (cannot verify zero warning/error/fatal)"
diff --git a/mihomo/render-mihomo-config.sh b/mihomo/render-mihomo-config.sh
index 72bd1a1..22a6df1 100755
--- a/mihomo/render-mihomo-config.sh
+++ b/mihomo/render-mihomo-config.sh
@@ -1,8 +1,8 @@
 #!/usr/bin/env bash
 # Sibling Docs: mihomo/README.md | Decisions: mihomo/DECISIONS.md
-# Generates the full-switch Mihomo config (Proton as a native WireGuard
-# outbound, WARP as a native Mihomo MASQUE outbound; real keys only in the
-# root-owned render). DRY_RUN=1 prints masked config.
+# Generates the full-switch Mihomo config for selectable routing presets
+# (PRESET=full|proton|warp|split, default full; ADR-019). Real keys live only
+# in the root-owned render. DRY_RUN=1 prints masked config.
 set -euo pipefail

 _on_err() {
@@ -21,41 +21,99 @@ AUTO_REDIRECT="${AUTO_REDIRECT:-false}"
 STRICT_ROUTE="${STRICT_ROUTE:-false}"
 PROTON_CONF="${PROTON_CONF:-/etc/wireguard/proton.conf}"
 USQUE_CONF="${USQUE_CONF:-/etc/usque/config.json}"
-# Optional third exit (ADR-014): Netherlands clash subscription for the porn
-# category + BitTorrent signals. No type filter: every proxy in that file is
-# eligible. FREE_NL_ENABLED=0 drops every free-nl block.
-FREE_NL_ENABLED="${FREE_NL_ENABLED:-1}"
-FREE_NL_URL="${FREE_NL_URL:-https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/country/NL/clash-0001.yaml}"
-case "$FREE_NL_ENABLED" in
-  0|1) ;;
-  *) echo "ERROR: FREE_NL_ENABLED must be 0 or 1 (got '$FREE_NL_ENABLED')" >&2; exit 1 ;;
+# Selectable routing preset (ADR-019):
+#   full   - default: ads REJECT, AI/Google/Spotify via Proton, porn/torrent via Free-NL, MATCH WARP
+#   proton - simple all-Proton: zero split rules (ads opt-in), MATCH via-proton
+#   warp   - simple all-WARP: zero split rules (ads opt-in), MATCH via-warp
+#   split  - AI/Google/Spotify via Proton, ads REJECT, MATCH via-warp (no Free-NL)
+PRESET="${PRESET:-full}"
+case "$PRESET" in
+  full|proton|warp|split) ;;
+  *) echo "ERROR: PRESET must be one of full, proton, warp, split (got '$PRESET')" >&2; exit 1 ;;
 esac
-# Reject retired US env gates (ADR-014) so callers cannot silently fail open
-# to the Netherlands free exit when trying to disable or override the old exit.
+# Reject retired US env gates (ADR-014) across every preset so callers cannot
+# silently fail open when trying to disable or override the retired US exit.
 if [ "${FREE_US_ENABLED+x}" = "x" ] || [ "${FREE_US_URL+x}" = "x" ]; then
   echo "ERROR: FREE_US_ENABLED and FREE_US_URL were replaced by FREE_NL_ENABLED and FREE_NL_URL (ADR-014)" >&2
   exit 1
 fi
-# Validate FREE_NL_URL before unquoted YAML interpolation to block scheme errors
-# and YAML key/comment injection (including newlines caught by [[:space:]]).
-case "$FREE_NL_URL" in
-  http://*|https://*) ;;
-  *) echo "ERROR: FREE_NL_URL must start with http:// or https:// (got '$FREE_NL_URL')" >&2; exit 1 ;;
-esac
-case "$FREE_NL_URL" in
-  *[[:space:]\"\'#\\]*)
-    echo "ERROR: FREE_NL_URL must not contain whitespace, quotes, '#', or backslashes" >&2
+# Optional third exit (ADR-014): supported only with PRESET=full. Non-full
+# presets fail closed if FREE_NL_ENABLED is set to anything other than 0 or if
+# FREE_NL_URL is supplied, preventing silent ignore of caller intent.
+if [ "$PRESET" = "full" ]; then
+  FREE_NL_ENABLED="${FREE_NL_ENABLED:-1}"
+  FREE_NL_URL="${FREE_NL_URL:-https://raw.githubusercontent.com/Au1rxx/free-vpn-subscriptions/main/output/country/NL/clash-0001.yaml}"
+  case "$FREE_NL_ENABLED" in
+    0|1) ;;
+    *) echo "ERROR: FREE_NL_ENABLED must be 0 or 1 (got '$FREE_NL_ENABLED')" >&2; exit 1 ;;
+  esac
+  # Validate FREE_NL_URL before unquoted YAML interpolation to block scheme errors
+  # and YAML key/comment injection (including newlines caught by [[:space:]]).
+  case "$FREE_NL_URL" in
+    http://*|https://*) ;;
+    *) echo "ERROR: FREE_NL_URL must start with http:// or https:// (got '$FREE_NL_URL')" >&2; exit 1 ;;
+  esac
+  case "$FREE_NL_URL" in
+    *[[:space:]\"\'#\\]*)
+      echo "ERROR: FREE_NL_URL must not contain whitespace, quotes, '#', or backslashes" >&2
+      exit 1
+      ;;
+  esac
+else
+  if [ "${FREE_NL_ENABLED+x}" = "x" ] && [ "$FREE_NL_ENABLED" != "0" ]; then
+    echo "ERROR: FREE_NL_ENABLED='$FREE_NL_ENABLED' is only supported with PRESET=full (got PRESET='$PRESET')" >&2
     exit 1
-    ;;
+  fi
+  if [ "${FREE_NL_URL+x}" = "x" ]; then
+    echo "ERROR: FREE_NL_URL is only supported with PRESET=full (got PRESET='$PRESET')" >&2
+    exit 1
+  fi
+  FREE_NL_ENABLED="0"
+  FREE_NL_URL=""
+fi
+# Server-side ad blocking (ADR-018/019): defaults on in full/split and off in
+# simple proton/warp presets so simple mode emits zero external rule-providers
+# unless the operator explicitly opts in with ADS_BLOCK_ENABLED=1.
+case "$PRESET" in
+  full|split) _default_ads="1" ;;
+  proton|warp) _default_ads="0" ;;
 esac
-# Server-side ad blocking (ADR-018): MetaCubeX/meta-rules-dat binary .mrs
-# domain rule-set rejected after physical/Tailscale/private guards and before
-# AI/Google/Spotify rules. ADS_BLOCK_ENABLED=0 drops both provider and rule.
-ADS_BLOCK_ENABLED="${ADS_BLOCK_ENABLED:-1}"
+ADS_BLOCK_ENABLED="${ADS_BLOCK_ENABLED:-$_default_ads}"
 case "$ADS_BLOCK_ENABLED" in
   0|1) ;;
   *) echo "ERROR: ADS_BLOCK_ENABLED must be 0 or 1 (got '$ADS_BLOCK_ENABLED')" >&2; exit 1 ;;
 esac
+# Derive preset capabilities so outbounds, secret parsing, sniffer, and rules
+# stay consistent from one single source of truth.
+USE_PROTON=0
+USE_WARP=0
+USE_SPLIT_RULES=0
+MATCH_TARGET=""
+case "$PRESET" in
+  full|split)
+    USE_PROTON=1
+    USE_WARP=1
+    USE_SPLIT_RULES=1
+    MATCH_TARGET="via-warp"
+    ;;
+  proton)
+    USE_PROTON=1
+    MATCH_TARGET="via-proton"
+    ;;
+  warp)
+    USE_WARP=1
+    MATCH_TARGET="via-warp"
+    ;;
+esac
+# Sniffing + qtype-65 stripping are required whenever domain-based routing or
+# domain ad blocking is active; simple single-exit presets disable both for
+# lower latency and native ECH passthrough (ADR-013/019).
+USE_SNIFFER=0
+DISABLE_QTYPE_65="false"
+if [ "$USE_SPLIT_RULES" = "1" ] || [ "$ADS_BLOCK_ENABLED" = "1" ]; then
+  USE_SNIFFER=1
+  DISABLE_QTYPE_65="true"
+fi
 DUMMY_KEY="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
 P_PRIV="$DUMMY_KEY"
 P_PUB="$DUMMY_KEY"
@@ -181,15 +239,21 @@ emit_config() {
     exclude_uid_line="  exclude-uid: [$_exclude_uids]"
   fi
   local include_tun_line="  include-interface: [lo, $TS_IFACE$DOCKER_IFACE_SUFFIX]"
-  parse_proton
-  parse_warp_masque
-  if [ "$DRY_RUN" != "1" ] && [ "$P_PRIV" = "$DUMMY_KEY" ]; then
-    echo "ERROR: Proton private key not readable from $PROTON_CONF (real render requires it; dummy fallback is preview-only)" >&2
-    exit 1
+  # Parse and require only the secret files the active preset actually uses
+  # (ADR-019). Unused upstreams stay on dummy keys and are omitted from YAML.
+  if [ "$USE_PROTON" = "1" ]; then
+    parse_proton
+    if [ "$DRY_RUN" != "1" ] && [ "$P_PRIV" = "$DUMMY_KEY" ]; then
+      echo "ERROR: Proton private key not readable from $PROTON_CONF (real render requires it; dummy fallback is preview-only)" >&2
+      exit 1
+    fi
   fi
-  if [ "$DRY_RUN" != "1" ] && { [ "$W_PRIV" = "$DUMMY_KEY" ] || [ "$W_PUB" = "$DUMMY_KEY" ]; }; then
-    echo "ERROR: WARP MASQUE keys not readable from $USQUE_CONF (real render requires them; dummy fallback is preview-only)" >&2
-    exit 1
+  if [ "$USE_WARP" = "1" ]; then
+    parse_warp_masque
+    if [ "$DRY_RUN" != "1" ] && { [ "$W_PRIV" = "$DUMMY_KEY" ] || [ "$W_PUB" = "$DUMMY_KEY" ]; }; then
+      echo "ERROR: WARP MASQUE keys not readable from $USQUE_CONF (real render requires them; dummy fallback is preview-only)" >&2
+      exit 1
+    fi
   fi
   # ADR-014 optional free-NL exit: provider + url-test group, porn rule
   # provider, and torrent-signal rules. Empty when FREE_NL_ENABLED=0 so the
@@ -262,7 +326,7 @@ ADS_PROV_EOF
     ads_rules_block='  - RULE-SET,category-ads-all,REJECT'
   fi
 cat <<YAML_EOF
-# Generated by render-mihomo-config.sh — full-switch (secrets only in root-owned real render; DRY_RUN masked).
+# Generated by render-mihomo-config.sh — preset=$PRESET ads=$ADS_BLOCK_ENABLED free_nl=$FREE_NL_ENABLED (secrets only in root-owned real render; DRY_RUN masked).
 mode: rule
 log-level: info
 ipv6: true
@@ -292,6 +356,11 @@ YAML_EOF
 cat <<YAML_EOF
   route-exclude-address:
 $ROUTE_EXCLUDE_ITEMS
+YAML_EOF
+  # Sniffer stays on whenever domain rules or ads need SNI; simple single-exit
+  # presets emit a disabled block so ECH can pass through (ADR-013/019).
+  if [ "$USE_SNIFFER" = "1" ]; then
+    cat <<'SNIFFER_ON_EOF'

 sniffer:
   enable: true
@@ -308,6 +377,17 @@ sniffer:
     HTTP:
       ports: [80, 8080, 8880]
       override-destination: true
+SNIFFER_ON_EOF
+  else
+    cat <<'SNIFFER_OFF_EOF'
+
+sniffer:
+  enable: false
+SNIFFER_OFF_EOF
+  fi
+  # ADR-011 direct Cloudflare DoH stays identical across every preset.
+  # disable-qtype-65 couples to the same domain-rule gate as the sniffer.
+  cat <<YAML_EOF

 dns:
   enable: true
@@ -324,9 +404,13 @@ dns:
   direct-nameserver: [1.1.1.1, 1.0.0.1]
   direct-nameserver-follow-policy: false
   proxy-server-nameserver: [1.1.1.1, 1.0.0.1]
-  disable-qtype-65: true
+  disable-qtype-65: $DISABLE_QTYPE_65

 proxies:
+YAML_EOF
+  # Emit only the upstream outbounds required by the active preset (ADR-019).
+  if [ "$USE_PROTON" = "1" ]; then
+    cat <<YAML_EOF
   - name: via-proton
     type: wireguard
     interface-name: $PHYS_IFACE
@@ -342,6 +426,10 @@ proxies:
         port: $P_PORT
         public-key: $P_PUB
         allowed-ips: ['0.0.0.0/0', '::/0']
+YAML_EOF
+  fi
+  if [ "$USE_WARP" = "1" ]; then
+    cat <<YAML_EOF
   - name: via-warp
     type: masque
     interface-name: $PHYS_IFACE
@@ -354,10 +442,21 @@ proxies:
     mtu: $W_MTU
     udp: true
     ip-version: dual
+YAML_EOF
+  fi
+  cat <<YAML_EOF
   - {name: via-physical, type: direct, interface-name: $PHYS_IFACE, ip-version: dual}
   - {name: via-tailscale, type: direct, interface-name: $TS_IFACE, ip-version: dual}
-$free_nl_block
-rule-providers:
+YAML_EOF
+  # Free-NL provider and url-test group exist only when PRESET=full enables them.
+  if [ -n "$free_nl_block" ]; then
+    printf '%s\n' "$free_nl_block"
+  fi
+  # Build rule-providers only for active domain sets. Simple presets with ads
+  # off omit the entire rule-providers key so Mihomo does not fetch unused lists.
+  local rule_providers_block=""
+  if [ "$USE_SPLIT_RULES" = "1" ]; then
+    rule_providers_block="$(cat <<'SPLIT_RP_EOF'
   openai:
     type: http
     behavior: domain
@@ -390,8 +489,30 @@ rule-providers:
     proxy: DIRECT
     path: ./rules/spotify.mrs
     url: https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/spotify.mrs
-$ads_provider_block
-$free_nl_porn_block
+SPLIT_RP_EOF
+)"
+  fi
+  if [ -n "$ads_provider_block" ]; then
+    if [ -n "$rule_providers_block" ]; then
+      rule_providers_block="${rule_providers_block}
+${ads_provider_block}"
+    else
+      rule_providers_block="$ads_provider_block"
+    fi
+  fi
+  if [ -n "$free_nl_porn_block" ]; then
+    if [ -n "$rule_providers_block" ]; then
+      rule_providers_block="${rule_providers_block}
+${free_nl_porn_block}"
+    else
+      rule_providers_block="$free_nl_porn_block"
+    fi
+  fi
+  if [ -n "$rule_providers_block" ]; then
+    printf 'rule-providers:\n%s\n' "$rule_providers_block"
+  fi
+  # Infrastructure guards are mandatory on every preset, including simple modes.
+  cat <<'RULES_GUARD_EOF'
 rules:
   - SRC-PORT,22,via-physical
   - DOMAIN-SUFFIX,ts.net,via-tailscale
@@ -404,7 +525,13 @@ rules:
   - IP-CIDR6,::1/128,via-physical,no-resolve
   - IP-CIDR6,fe80::/10,via-physical,no-resolve
   - IP-CIDR6,fc00::/7,via-physical,no-resolve          # after the Tailscale /48 above
-$ads_rules_block
+RULES_GUARD_EOF
+  if [ -n "$ads_rules_block" ]; then
+    printf '%s\n' "$ads_rules_block"
+  fi
+  # Domain split rules apply only to full and split presets (ADR-019).
+  if [ "$USE_SPLIT_RULES" = "1" ]; then
+    cat <<'SPLIT_RULES_EOF'
   - DOMAIN-SUFFIX,openai.com,via-proton
   - DOMAIN-SUFFIX,chatgpt.com,via-proton
   - DOMAIN-SUFFIX,anthropic.com,via-proton
@@ -418,9 +545,12 @@ $ads_rules_block
   - RULE-SET,google,via-proton
   - RULE-SET,spotify,via-proton
   - GEOIP,google,via-proton,no-resolve
-$free_nl_rules_block
-  - MATCH,via-warp
-YAML_EOF
+SPLIT_RULES_EOF
+  fi
+  if [ -n "$free_nl_rules_block" ]; then
+    printf '%s\n' "$free_nl_rules_block"
+  fi
+  printf '  - MATCH,%s\n' "$MATCH_TARGET"
 }

 if [ "$DRY_RUN" = "1" ]; then
@@ -436,7 +566,7 @@ emit_config > "$TMP_FILE"
 chmod 600 "$TMP_FILE"
 mv "$TMP_FILE" "$OUT"
 trap - EXIT
-echo "Rendered $OUT (physical subnet: $ENS3_SUBNET)"
+echo "Rendered $OUT (preset: $PRESET, physical subnet: $ENS3_SUBNET)"

 BIN="${MIHOMO_BIN:-}"
 if [ -z "$BIN" ]; then
```
<!-- END_GIT_DIFF -->
