# Task 14: Align server DNS with each preset's active exit tunnel (all presets)

**File:** `tasks/qa/14-tunnel-aligned-server-dns.md`
**Source:** manager
**Type:** improvement
**Status:** in-progress
**Submitted:** 2026-12-25T14:48:13Z
**Started:** 2026-12-25T14:45:56Z

## Source Context

- `AGENTS.md`
- `docs/conventions.md`
- `mihomo/render-mihomo-config.sh` (lines 80-115 and 385-415)
- `mihomo/config.example.yaml` (lines 45-66)
- `mihomo/probe-mihomo.sh` (lines 145-210)
- `mihomo/mihomo.service`
- `mihomo/ipv6-forwarding.conf`
- `mihomo/README.md`
- `mihomo/DECISIONS.md`
- `ts-relay/clients/mihomo-tailscale.yaml` (read-only verification of dual-stack parity)
- `CHANGELOG.md`

## Goal

Eliminate the BrowserLeaks exit-region DNS geo-mismatch across all four server presets (`full`, `split`, `proton`, `warp`) by routing server `dns.nameserver` through each preset's active exit tunnel (`#via-proton` / `#via-warp`), removing `8.8.8.8` (Google Belgium), adding a deterministic DNS-tunnel check to `mihomo/probe-mihomo.sh`, and preserving full end-to-end dual-stack IPv4 + IPv6 support across the entire system.

## Manager's Notes

- Approved Option O1 (D1b) across all four presets (`full`, `split`, `proton`, `warp`):
  - `proton`: `nameserver: [1.1.1.1#via-proton, 1.0.0.1#via-proton]` (Los Angeles US match, 100% proven IPv6 `AAAA`).
  - `warp`: `nameserver: [1.1.1.1#via-warp, 1.0.0.1#via-warp]` (Cloudflare FR match).
  - `full` and `split`: default `nameserver: [1.1.1.1#via-warp, 1.0.0.1#via-warp]` plus `nameserver-policy` routing AI, Google, and Spotify (`rule-set:openai/anthropic/google/spotify` and all 8 inline `+.domain` suffixes) to `[1.1.1.1#via-proton, 1.0.0.1#via-proton]`. Free-NL porn stays on `#via-warp` so untrusted free nodes never see DNS.
- Remove `8.8.8.8` everywhere on the server (`default-nameserver`, `direct-nameserver`, and `proxy-server-nameserver` stay direct `[1.1.1.1, 1.0.0.1]` for zero bootstrap deadlocks).
- Explicit Manager requirement: verify the entire system preserves full dual-stack IPv4 + IPv6 (`ipv6: true`, `tun.inet6-address`, `SKIP_SYSTEM_IPV6_CHECK=1`, `ipv6-forwarding.conf`, `dns.ipv6: true`, `dns.ipv6-timeout: 300`, `ip-version: dual` on every outbound, IPv4+IPv6 guards, and client dual-stack parity).
- Keep `ts-relay/` untouched (no phone YAML reload needed). Live apply (`sudo PRESET=proton bash mihomo/install-service.sh`, `sudo PRESET=proton bash mihomo/probe-mihomo.sh`, and BrowserLeaks re-test) remains a Manager step.

## Local TODOs

- [x] Update `mihomo/render-mihomo-config.sh` with `DNS_DEFAULT_TARGET`, tunneled `#via-proton`/`#via-warp` `nameserver`, split `nameserver-policy` for `full`/`split`, and `[1.1.1.1, 1.0.0.1]` bootstrap (removing `8.8.8.8`)
- [x] Mirror default `PRESET=full` tunnel-aligned DNS block in `mihomo/config.example.yaml`
- [x] Add `_dns_tunnel_check` live config verification helper to `mihomo/probe-mihomo.sh`
- [x] Sync `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-021`), and `CHANGELOG.md`
- [x] Run full non-root verification suite covering all 4 presets, full system dual-stack IPv4+IPv6 invariants, 6 `mihomo -t` checks, and 9 `_dns_tunnel_check` unit tests

## Acceptance Criteria

- [x] `mihomo/render-mihomo-config.sh` emits `1.1.1.1#via-proton` / `1.0.0.1#via-proton` in `proton`, `1.1.1.1#via-warp` / `1.0.0.1#via-warp` in `warp`, and `#via-warp` default plus `#via-proton` AI/Google/Spotify `nameserver-policy` in `full` and `split`, with direct `[1.1.1.1, 1.0.0.1]` bootstrap and zero `8.8.8.8`
- [x] Full dual-stack IPv4 + IPv6 support is verified intact across all 4 server presets, `mihomo/mihomo.service`, `mihomo/ipv6-forwarding.conf`, `mihomo/config.example.yaml`, and untouched `ts-relay/clients/mihomo-tailscale.yaml`
- [x] `mihomo/config.example.yaml` mirrors default `PRESET=full` tunnel-aligned DNS with dummy keys only
- [x] `mihomo/probe-mihomo.sh` verifies live `/etc/mihomo/config.yaml` DNS tunnel alignment (`_dns_tunnel_check`) alongside `_dns_check` real public IPv4 + IPv6 resolution
- [x] All 4 server presets (`full`, `split`, `proton`, `warp`), `mihomo/config.example.yaml`, and `ts-relay/clients/mihomo-tailscale.yaml` pass non-root `/usr/local/bin/mihomo -t`
- [x] All 9 `_dns_tunnel_check` unit tests pass with exit code 0 and empty stderr
- [x] `mihomo/README.md`, `mihomo/DECISIONS.md` (`ADR-021`), and `CHANGELOG.md` are synced; `ts-relay/` has zero modifications
- [x] Live apply remains a Manager `sudo` step with zero `sudo -S` password piping

## Verification Evidence

- **Test command:** `rtk test bash -s <<'EOF' ... EOF` (raw rerun after catching `#via-proton` comment-stripping bug in `_dns_tunnel_check`)
- **Expected result:** `DUAL_STACK_AND_TUNNEL_DNS_INVARIANTS_OK`, 6/6 `mihomo -t` `test is successful`, `DNS_TUNNEL_CHECK_UNIT_TESTS_OK`, `TASK14_SUITE_OK`, exit code 0.
- **Actual result:** Raw rerun passed with `DUAL_STACK_AND_TUNNEL_DNS_INVARIANTS_OK`, 6/6 `mihomo -t` `test is successful` (`t-full.yaml` 3525ms incl. MMDB download, `t-split.yaml` 2ms, `t-proton.yaml` 1ms, `t-warp.yaml` 2ms, `t-example.yaml` 3ms, `ts-relay/clients/mihomo-tailscale.yaml` 52ms), `DNS_TUNNEL_CHECK_UNIT_TESTS_OK` (9/9 cases, empty stderr), and `TASK14_SUITE_OK`.
- **Exit code:** 0
- **Stack-skill skip record:** root `/home/mohammad/vpn-split-exit`; marker scan `mihomo/*.sh, mihomo/*.yaml, ts-relay/clients/*.yaml, ts-relay/*.py`; matched skills `none`; reason `shell/Mihomo/systemd/Python stdlib repo — no app-stack skill matches; DSP in docs/conventions.md + bash -n + mihomo -t used`.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [x] Build/Test/Lint pass with exit code 0
- [x] `lint_task_file` passes on the active task file
- [x] `CHANGELOG.md` updated via Parse-Then-Append
- [x] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** If an active upstream tunnel (`via-proton` or `via-warp`) goes down, tunneled DNS stalls alongside tunnel traffic; bootstrap and `DIRECT` providers remain unblocked via direct `[1.1.1.1, 1.0.0.1]`. Cold DNS latency in `PRESET=proton` rises from `~9 ms` to `~130–160 ms` (warm ARC cache stays `0 ms`, and US CDN edges improve browsing latency).
- **Rollback plan:** Revert commit and run `sudo PRESET=proton bash mihomo/install-service.sh`, or switch presets via `sudo PRESET=warp bash mihomo/install-service.sh`.

---

## Execution Log & Reasoning

Created following Manager approval of Option O1 (D1b) with explicit end-to-end dual-stack IPv4 + IPv6 verification requirement; claimed into `tasks/in-progress/` via `claim_next`.

- **Renderer (`mihomo/render-mihomo-config.sh`):** Added `DNS_DEFAULT_TARGET="$MATCH_TARGET"`, tunneled `nameserver` (`1.1.1.1#$DNS_DEFAULT_TARGET`, `1.0.0.1#$DNS_DEFAULT_TARGET`), split `nameserver-policy` entries under `USE_SPLIT_RULES=1` (`rule-set:openai/anthropic/google/spotify` and 8 inline `+.domain` suffixes mapped to `[1.1.1.1#via-proton, 1.0.0.1#via-proton]`), and removed `8.8.8.8` from all DNS lists while keeping direct `[1.1.1.1, 1.0.0.1]` bootstrap.
- **Example config (`mihomo/config.example.yaml`):** Mirrored `PRESET=full` tunnel-aligned DNS block with dummy keys intact.
- **Probe (`mihomo/probe-mihomo.sh`):** Updated DNS section header to `ADR-011/020/021` and added `_dns_tunnel_check()` verifying live `/etc/mihomo/config.yaml` matches the active preset's DNS tunnel target, split policy, and absence of `8.8.8.8`.
- **Unit-test bug caught & fixed:** Initial raw verification run caught `ln.split("#", 1)[0]` inside `_dns_tunnel_check()` stripping Mihomo proxy suffixes (`#via-proton` / `#via-warp`). Fixed to skip full-line comments (`^\s*#`) and strip only whitespace-preceded inline comments (`\s+#.*$`). Re-ran full verification suite; 9/9 `_dns_tunnel_check` tests passed.
- **Living docs & changelog:** Updated `mihomo/README.md`, appended `ADR-021` to `mihomo/DECISIONS.md`, and appended under `CHANGELOG.md` `## [Unreleased]` -> `### Changed` via Parse-Then-Append. `ts-relay/` untouched.
- **Manager post-closure steps (not run by Hands):** Run `sudo PRESET=proton bash mihomo/install-service.sh`, then `sudo PRESET=proton bash mihomo/probe-mihomo.sh`, and re-test BrowserLeaks (no phone reload needed).

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/CHANGELOG.md b/CHANGELOG.md
index 8315970..aa22a2d 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -55,6 +55,7 @@
 - Dual-stack dial (ADR-017): those same outbounds use `ip-version: dual`. Full IPv6 support stays on. The probe still requires forced IPv6 egress, and a plain request may report IPv4 or IPv6.
 - Client DNS and direct path (`ts-relay/` ADR-005): foreign lookups use Cloudflare DoH over IPv4 and IPv6 through `#tailscale`; Iranian bootstrap and DIRECT lookups stay on the Iranian UDP resolvers; `rule-set:ir` returns real addresses; client direct rules use outbound `direct` with `ip-version: dual`. Server and client DNS set `ipv6-timeout: 300` so AAAA is not dropped after the default 100ms wait.
 - Task 13 (`mihomo/` and `ts-relay/` DNS speed & anti-hijack, server ADR-020 / client ADR-007): switched server Mihomo DNS lists in `mihomo/render-mihomo-config.sh` and `mihomo/config.example.yaml` to plain UDP `1.1.1.1`/`1.0.0.1`/`8.8.8.8` (retaining `redir-host`, `arc`, and full IPv6), added `_dns_check` public-IP validation and `dig` ms timing readout to `mihomo/probe-mihomo.sh`, hardened `ts-relay/clients/mihomo-tailscale.yaml` with encrypted `https://free.shecan.ir/dns-query#direct` for direct/IR/Tailscale bootstrap while keeping `tun.dns-hijack` as local anti-leak protection, removed four dead Electro DNS bypass entries (`78.157.42.100/101`), and synced slice docs.
+- Task 14 (`mihomo/` tunnel-aligned server DNS, ADR-021): routed server `dns.nameserver` through each preset's active exit (`#via-proton` for `proton`, `#via-warp` for `warp`/`split`/`full`), added `#via-proton` `nameserver-policy` entries for AI/Google/Spotify in `full` and `split`, removed `8.8.8.8` (eliminating Google Belgium DNS mismatch), kept direct `[1.1.1.1, 1.0.0.1]` bootstrap and full dual-stack IPv4+IPv6 across all presets, added `_dns_tunnel_check` to `mihomo/probe-mihomo.sh`, and synced docs.

 ### Removed

diff --git a/mihomo/DECISIONS.md b/mihomo/DECISIONS.md
index 5db0e04..36f0c3a 100644
--- a/mihomo/DECISIONS.md
+++ b/mihomo/DECISIONS.md
@@ -374,3 +374,17 @@ ships a release containing the fix, then pin that release instead.

 **Consequences:** Eliminates idle TLS/H2 wake-up spikes on cold lookups while keeping `0 ms` ARC cache hits and multi-provider resilience. Trade-off: VPS-to-Cloudflare/Google DNS queries traverse the FR datacenter uplink unencrypted. Apply live with `sudo PRESET=proton bash mihomo/install-service.sh` and `sudo PRESET=proton bash mihomo/probe-mihomo.sh`. Rollback: restore `https://1.1.1.1/dns-query` and `https://1.0.0.1/dns-query` in `render-mihomo-config.sh` and re-run `install-service.sh`.

+## ADR-021 (2026-12-25): Align server DNS with each preset's active exit tunnel across all presets
+
+**Status:** Accepted (Manager-approved Option O1 / D1b; supersedes ADR-020 direct `nameserver` transport while preserving `redir-host`, `arc` cache, and full dual-stack IPv4+IPv6).
+
+**Context:** After deploying `PRESET=proton` with `ADR-020` direct FR VPS UDP DNS (`1.1.1.1`, `1.0.0.1`, `8.8.8.8`), BrowserLeaks confirmed zero Iran or VPS IP leaks (`146.70.230.132` and `2a0d:5600:4f:22::12` both Los Angeles US) but reported `50` EU DNS servers (`46` Google Brussels from `8.8.8.8` and `4` Cloudflare Paris from `1.1.1.1`/`1.0.0.1`) because server Mihomo dialed DNS directly over `ens3` instead of through the active exit tunnel. Non-root `/usr/local/bin/mihomo -t` verified all tunnel-aligned DNS shapes (`#via-proton`, `#via-warp`, and split `rule-set:` `nameserver-policy`) in `0–2 ms` with zero warnings.
+
+**Decision:**
+- Derive `DNS_DEFAULT_TARGET="$MATCH_TARGET"` in `mihomo/render-mihomo-config.sh` and emit `nameserver: [1.1.1.1#$DNS_DEFAULT_TARGET, 1.0.0.1#$DNS_DEFAULT_TARGET]` (`#via-proton` for `proton`, `#via-warp` for `full`/`split`/`warp`), eliminating the EU/US geo-mismatch while preserving 100% proven `A` + `AAAA` dual-stack IPv6 resolution.
+- In `full` and `split` presets (`USE_SPLIT_RULES=1`), route Proton-bound AI, Google, and Spotify `rule-set:` and inline `+.domain` keys in `nameserver-policy` through `[1.1.1.1#via-proton, 1.0.0.1#via-proton]` so split domains resolve in Los Angeles US alongside their Proton exit; keep `category-porn` on `#via-warp` so untrusted free-NL nodes never see DNS queries.
+- Remove `8.8.8.8` everywhere on the server (eliminating all Google Belgium servers) and keep direct `[1.1.1.1, 1.0.0.1]` for `default-nameserver`, `direct-nameserver`, and `proxy-server-nameserver` so tunnel startup and `DIRECT` provider downloads never deadlock.
+- Mirror `PRESET=full` in `mihomo/config.example.yaml` and add `_dns_tunnel_check` to `mihomo/probe-mihomo.sh` verifying live `/etc/mihomo/config.yaml` alignment alongside real public IPv4/IPv6 `_dns_check`. Leave `ts-relay/` untouched (no phone YAML reload required).
+
+**Consequences:** BrowserLeaks DNS region matches the active exit on every preset (Cloudflare Los Angeles US on `proton`, Cloudflare FR on `warp`, per-exit aligned on `full`/`split`), ARC warm hits stay `0 ms`, and US CDN edges align with Proton LA egress. Trade-off: cold lookups in `PRESET=proton` add one FR-to-US WireGuard RTT (`~130–160 ms`). Apply live with `sudo PRESET=proton bash mihomo/install-service.sh` and `sudo PRESET=proton bash mihomo/probe-mihomo.sh`. Rollback: revert commit and re-run `install-service.sh`.
+
diff --git a/mihomo/README.md b/mihomo/README.md
index 2eb4fe1..340ace7 100644
--- a/mihomo/README.md
+++ b/mihomo/README.md
@@ -7,7 +7,7 @@
 Domain/SNI-based routing as the only routing brain. Kernel IP routing cannot
 express "AI services behind Cloudflare → Proton" without swallowing whole
 CDN ranges. Mihomo TUN intercepts host traffic, matches domains (redir-host
-real-IP DNS over plain UDP 1.1.1.1/1.0.0.1/8.8.8.8 (ADR-020) + TLS/QUIC/HTTP sniffing), and exits through:
+real-IP DNS over tunnel-aligned UDP 1.1.1.1/1.0.0.1 (ADR-021) + TLS/QUIC/HTTP sniffing), and exits through:

 - `via-proton` — native userspace WireGuard to Proton (US), keys from
   `/etc/wireguard/proton.conf` at render time.
@@ -45,14 +45,14 @@ Dry-runs are always masked.

 ## Presets (ADR-019)

-`PRESET=full|proton|warp|split` (default `full`) selects the server routing shape. `ADR-020` plain UDP (`redir-host` + ARC) and full IPv6 stay unchanged on every preset.
+`PRESET=full|proton|warp|split` (default `full`) selects the server routing shape. `ADR-021` tunnel-aligned UDP DNS (`redir-host` + ARC) and full dual-stack IPv4+IPv6 stay active on every preset.

 | Preset | Outbounds | Split rules | `ADS_BLOCK_ENABLED` default | Sniffer | DNS |
 |---|---|---|---|---|---|
-| `full` (default) | `via-proton`, `via-warp`, `via-free-nl` | ads `REJECT`, AI/Google/Spotify → `via-proton`, porn/torrent → `via-free-nl`, `MATCH,via-warp` | `1` | on | ADR-020 UDP |
-| `proton` | `via-proton` | none (`MATCH,via-proton`) | `0` (opt-in `1`) | off unless ads `1` | ADR-020 UDP |
-| `warp` | `via-warp` | none (`MATCH,via-warp`) | `0` (opt-in `1`) | off unless ads `1` | ADR-020 UDP |
-| `split` | `via-proton`, `via-warp` | ads `REJECT`, AI/Google/Spotify → `via-proton`, `MATCH,via-warp` (no Free-NL) | `1` | on | ADR-020 UDP |
+| `full` (default) | `via-proton`, `via-warp`, `via-free-nl` | ads `REJECT`, AI/Google/Spotify → `via-proton`, porn/torrent → `via-free-nl`, `MATCH,via-warp` | `1` | on | `#via-warp` + split `#via-proton` (ADR-021) |
+| `proton` | `via-proton` | none (`MATCH,via-proton`) | `0` (opt-in `1`) | off unless ads `1` | `#via-proton` (ADR-021) |
+| `warp` | `via-warp` | none (`MATCH,via-warp`) | `0` (opt-in `1`) | off unless ads `1` | `#via-warp` (ADR-021) |
+| `split` | `via-proton`, `via-warp` | ads `REJECT`, AI/Google/Spotify → `via-proton`, `MATCH,via-warp` (no Free-NL) | `1` | on | `#via-warp` + split `#via-proton` (ADR-021) |

 Every preset keeps the 11 infrastructure guards, Docker bridge capture, and `cloudflared` UID exclusion.

diff --git a/mihomo/config.example.yaml b/mihomo/config.example.yaml
index cf6e8fc..70232f7 100644
--- a/mihomo/config.example.yaml
+++ b/mihomo/config.example.yaml
@@ -49,16 +49,27 @@ dns:
   ipv6-timeout: 300
   cache-algorithm: arc
   enhanced-mode: redir-host
-  default-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
+  default-nameserver: [1.1.1.1, 1.0.0.1]
   nameserver-policy:
     '+.ts.net': '100.100.100.100'
+    'rule-set:openai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    'rule-set:anthropic': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    'rule-set:google': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    'rule-set:spotify': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.openai.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.chatgpt.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.anthropic.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.claude.ai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.gemini.google.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.googleapis.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.spotify.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.scdn.co': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
   nameserver:
-    - 1.1.1.1
-    - 1.0.0.1
-    - 8.8.8.8
-  direct-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
+    - 1.1.1.1#via-warp
+    - 1.0.0.1#via-warp
+  direct-nameserver: [1.1.1.1, 1.0.0.1]
   direct-nameserver-follow-policy: false
-  proxy-server-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
+  proxy-server-nameserver: [1.1.1.1, 1.0.0.1]
   disable-qtype-65: true

 proxies:
diff --git a/mihomo/probe-mihomo.sh b/mihomo/probe-mihomo.sh
index 5f8fe12..4d1b952 100755
--- a/mihomo/probe-mihomo.sh
+++ b/mihomo/probe-mihomo.sh
@@ -142,7 +142,7 @@ case "$PRESET" in
     ;;
 esac

-echo "== Real-IP DNS (redir-host, no fake-ip, ADR-011/020) =="
+echo "== Real-IP DNS (redir-host, no fake-ip, ADR-011/020/021) =="
 # Verify Mihomo returns real public IPv4/IPv6 answers (never fake-ip, CGNAT,
 # private, or ULA ranges that trigger SSRF guards in tools such as blowsh)
 # and report measured dig query latency in milliseconds (warn only if >500ms).
@@ -202,6 +202,91 @@ _dns4_raw="$(dig +noall +answer +stats +time=5 @1.1.1.1 ipleak.net A 2>/dev/null
 _dns_check "ipleak.net" "A" "$_dns4_raw"
 _dns6_raw="$(dig +noall +answer +stats +time=5 @1.1.1.1 ipleak.net AAAA 2>/dev/null || true)"
 _dns_check "ipleak.net" "AAAA" "$_dns6_raw"
+_dns_tunnel_check() {
+  # Verify rendered/live /etc/mihomo/config.yaml aligns DNS with the active
+  # preset's exit tunnel (#via-proton or #via-warp), keeps split policy on
+  # full/split only, and removes 8.8.8.8 (ADR-021). Fails closed if unreadable.
+  local preset="$1" cfg_text="$2"
+  if [ -z "$cfg_text" ]; then
+    fail "DNS tunnel alignment unreadable in /etc/mihomo/config.yaml (root required)"
+    return
+  fi
+  local msg
+  if msg="$(CFG_TEXT="$cfg_text" PRESET_NAME="$preset" python3 - <<'PY'
+import os, re, sys
+
+preset = os.environ["PRESET_NAME"]
+text = os.environ.get("CFG_TEXT", "")
+# Extract top-level dns: block cleanly, ignoring comments.
+lines = text.splitlines()
+in_dns = False
+dns_lines = []
+for ln in lines:
+    if re.match(r"^dns:\s*(#.*)?$", ln):
+        in_dns = True
+        continue
+    if in_dns:
+        if re.match(r"^[A-Za-z0-9_-]+:", ln):
+            break
+        if re.match(r"^\s*#", ln):
+            continue
+        # Strip inline YAML comments only (whitespace before '#') so proxy
+        # suffixes like 1.1.1.1#via-proton and 1.0.0.1#via-warp stay intact.
+        stripped = re.sub(r"\s+#.*$", "", ln).rstrip()
+        if stripped:
+            dns_lines.append(stripped)
+
+if not dns_lines:
+    print("missing dns section")
+    raise SystemExit(1)
+
+dns_joined = "\n".join(dns_lines)
+if "8.8.8.8" in dns_joined:
+    print("unexpected 8.8.8.8 in dns section")
+    raise SystemExit(1)
+
+want_default = "via-proton" if preset == "proton" else "via-warp"
+ns_entries = []
+policy_lines = []
+sub = ""
+for ln in dns_lines:
+    m_sub = re.match(r"^  ([A-Za-z0-9_-]+):", ln)
+    if m_sub:
+        sub = m_sub.group(1)
+        continue
+    if sub == "nameserver":
+        m_item = re.match(r"^\s*-\s*['\"]?([^'\"]+)['\"]?$", ln)
+        if m_item:
+            ns_entries.append(m_item.group(1).strip())
+    elif sub == "nameserver-policy":
+        policy_lines.append(ln.strip())
+
+want_ns = [f"1.1.1.1#{want_default}", f"1.0.0.1#{want_default}"]
+if ns_entries != want_ns:
+    print(f"nameserver={ns_entries!r}, expected {want_ns!r}")
+    raise SystemExit(1)
+
+policy_text = "\n".join(policy_lines)
+if preset in ("full", "split"):
+    for rs in ("rule-set:openai", "rule-set:anthropic", "rule-set:google", "rule-set:spotify"):
+        if not any(rs in pl and "1.1.1.1#via-proton" in pl and "1.0.0.1#via-proton" in pl for pl in policy_lines):
+            print(f"missing #via-proton nameserver-policy for {rs}")
+            raise SystemExit(1)
+    print(f"default=#{want_default}, split=#via-proton, no 8.8.8.8")
+else:
+    if "rule-set:" in policy_text:
+        print(f"unexpected rule-set policy in PRESET={preset}")
+        raise SystemExit(1)
+    print(f"default=#{want_default}, no 8.8.8.8")
+PY
+  )"; then
+    pass "DNS tunnel alignment matches PRESET=$preset ($msg)"
+  else
+    fail "DNS tunnel alignment mismatch for PRESET=$preset (${msg:-unknown})"
+  fi
+}
+_dns_cfg_raw="$(cat /etc/mihomo/config.yaml 2>/dev/null || sudo -n cat /etc/mihomo/config.yaml 2>/dev/null || true)"
+_dns_tunnel_check "$PRESET" "$_dns_cfg_raw"

 echo "== Egress: default path (preset=$PRESET) =="
 TRACE="$(curl -sk -m 15 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null || true)"
diff --git a/mihomo/render-mihomo-config.sh b/mihomo/render-mihomo-config.sh
index 4f4232d..5bea1ce 100755
--- a/mihomo/render-mihomo-config.sh
+++ b/mihomo/render-mihomo-config.sh
@@ -105,6 +105,9 @@ case "$PRESET" in
     MATCH_TARGET="via-warp"
     ;;
 esac
+# Align default server DNS with the active preset's exit tunnel (ADR-021) so
+# DNS geolocation matches data egress across all four presets.
+DNS_DEFAULT_TARGET="$MATCH_TARGET"
 # Sniffing + qtype-65 stripping are required whenever domain-based routing or
 # domain ad blocking is active; simple single-exit presets disable both for
 # lower latency and native ECH passthrough (ADR-013/019).
@@ -385,10 +388,11 @@ sniffer:
   enable: false
 SNIFFER_OFF_EOF
   fi
-  # ADR-020 (updating ADR-011 transport): plain UDP Cloudflare + Google DNS
-  # removes idle TLS/H2 wake-up spikes while retaining redir-host, ARC cache,
-  # and full IPv6 AAAA resolution across every preset.
-  # disable-qtype-65 couples to the same domain-rule gate as the sniffer.
+  # ADR-021 (updating ADR-020): tunnel server DNS through each preset's active
+  # exit so DNS geolocation matches data egress across all four presets while
+  # preserving redir-host, ARC cache, and full dual-stack IPv4+IPv6 support.
+  # Bootstrap/provider DNS stays direct [1.1.1.1, 1.0.0.1] (zero 8.8.8.8) so
+  # tunnel startup and DIRECT provider fetches never deadlock.
   cat <<YAML_EOF

 dns:
@@ -397,16 +401,35 @@ dns:
   ipv6-timeout: 300
   cache-algorithm: arc
   enhanced-mode: redir-host
-  default-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
+  default-nameserver: [1.1.1.1, 1.0.0.1]
   nameserver-policy:
     '+.ts.net': '100.100.100.100'
+YAML_EOF
+  # In full and split presets, resolve Proton-routed AI, Google, and Spotify
+  # domains via #via-proton so their DNS matches their US Proton exit (ADR-021).
+  if [ "$USE_SPLIT_RULES" = "1" ]; then
+    cat <<'SPLIT_DNS_POLICY_EOF'
+    'rule-set:openai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    'rule-set:anthropic': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    'rule-set:google': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    'rule-set:spotify': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.openai.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.chatgpt.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.anthropic.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.claude.ai': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.gemini.google.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.googleapis.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.spotify.com': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+    '+.scdn.co': [1.1.1.1#via-proton, 1.0.0.1#via-proton]
+SPLIT_DNS_POLICY_EOF
+  fi
+  cat <<YAML_EOF
   nameserver:
-    - 1.1.1.1
-    - 1.0.0.1
-    - 8.8.8.8
-  direct-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
+    - 1.1.1.1#$DNS_DEFAULT_TARGET
+    - 1.0.0.1#$DNS_DEFAULT_TARGET
+  direct-nameserver: [1.1.1.1, 1.0.0.1]
   direct-nameserver-follow-policy: false
-  proxy-server-nameserver: [1.1.1.1, 1.0.0.1, 8.8.8.8]
+  proxy-server-nameserver: [1.1.1.1, 1.0.0.1]
   disable-qtype-65: $DISABLE_QTYPE_65

 proxies:
```
<!-- END_GIT_DIFF -->
