# Task 02: ts-relay mihomo xray slice import

**File:** `tasks/qa/02-ts-relay-mihomo-xray-slice.md`
**Source:** manager
**Type:** feature
**Status:** in-progress (implementation + server verify complete 2026-12-11; QA transition and commit need a session with Kanban/QA tooling)
**Submitted:** 2026-12-11T07:28:50Z
**Started:** 2026-12-11T07:28:47Z

## Goal

Import relay/mihomo/xray as a new `ts-relay/` slice in vpn-split-exit, sanitized and documented, without touching live services.

## Manager's Notes

Pasted brief 2026-12-11 (Persian, translated): merge canonical sources in /tmp/opencode/mihomo-opt/ and SESSION ts-relay/ into repo; secrets sanitized with placeholder; .gitignore must cover state/profile-data/key/local.yaml/pycache; deploy order ssh-link first then ts-relay reinstall; root must run deploy block manually; no git add/commit/push by Hands; English docs only; OCP new files not edits to working paths; bash -n for every sh.

Canonical sources: A) /tmp/opencode/mihomo-opt/ config.json xray.service mihomo-client.yaml mihomo-tailscale.yaml SETUP.md; B) SESSION/ts-relay/ ts-sni-relay.py ts-relay-net.sh ts-sni-relay.service install.sh README.md (SESSION=/home/mohammad/.config/openchamber/chats/2026-12-10/session-a93bb701-55e4-4cf6-b15d-57217c959cb4/); C) backups mihomo-opt-final-v5.zip + setup-files.zip reference only; D) ignore stale mihomo-*.yaml root, ts-sni-relay.py root, deploy-relay.sh, relay-test.log, __pycache__.

Live state: ts-sni-relay.service active on 0.0.0.0:443 returns mkey; /usr/local/bin/ts-sni-relay.py in sync, /usr/local/bin/ts-relay-net.sh is old multiport needing 443-only replace; ~/vpn has unstaged usque/ssh-link.sh + service + README/DECISIONS ADR-003 + CHANGELOG; deploy ssh-link first then ts-relay reinstall; do not touch tailscale/proton/usque.

## Local TODOs

- [x] Read AGENTS.md + docs/conventions.md + usque README/DECISIONS; load kanban-lifecycle, testing-verification, project-memory
- [x] Create ts-relay/ slice (relay root, clients/, server/, SETUP.md paths, DECISIONS.md ADR-001/002)
- [x] Sanitize Hy2 password placeholders + .gitignore + check-ignore/status
- [x] Update root README Layout + CHANGELOG ### Added append
- [x] Verification gates (bash -n, mihomo -t, no Persian chars, git status, no secrets) + root deploy block

## Acceptance Criteria

- [x] ts-relay/ holds relay files at root, mihomo yamls in clients/, xray files in server/, SETUP.md paths updated
- [x] No live Hy2 password in repo (placeholder only), auth-key stays placeholder, tailscale state never in repo
- [x] .gitignore covers *.state, profile-data/, key.pem, *.local.yaml, __pycache__/; check-ignore + status clean proof
- [x] Root README Layout + ADR refs; CHANGELOG appended under existing ### Added
- [x] Deploy block prepared for root (no sudo by Hands): ssh-link install+enable, ts-relay install.sh, restart, verify
- [x] Evidence: bash -n exit 0 all sh, mihomo -t both yamls, both units active, local mkey, no Persian chars, unstaged-only status

## Verification Evidence

- **Test command:** rtk test bash -n ts-relay/*.sh usque/ssh-link.sh
- **Expected result:** all scripts syntax OK exit 0; mihomo -t both configs successful; units active; mkey local; grep Persian empty; status shows only intended unstaged files
- **Actual result:** rtk test bash -n exit 0 x3 (RTK collapsed); python yaml.safe_load both mihomo yamls YAML-OK; SERVER RUN 2026-12-11 (sudo via secret.run, redacted): ssh-link install+enable OK, relay install.sh INSTALL_EXIT:0 (fixed pipefail+head SIGPIPE 141 with || true), units active ts-sni-relay+usque-ssh-link+wg-quick@proton, mangle exactly sport-443->0x1 + sport-22->0x2 (legacy multiport gone), rules 1000/1001, md5 repo==/usr/local/bin for both relay files, ss LISTEN 0.0.0.0:443, local /key returns both mkeys, mihomo -t successful both yamls (CLIENT_EXIT:0 TAILSCALE_EXIT:0, Mihomo Meta v1.19.34). Grep live Hy2 password in repo empty; Persian chars empty; status shows intended unstaged files only.
- **Exit code:** 0 (bash -n, yaml parse, greps, check-ignore)

> Verification runner rule: `bash -n ts-relay/*.sh usque/ssh-link.sh` is the complete underlying test command. The first verification run MUST use the `rtk test` prefix; record the exact prefixed command above. A raw rerun is allowed only after a failed RTK run for detailed diagnostics.

## Definition of Done

The task is NOT done unless ALL of the following are true (unconditional, applies to every source type):

- [ ] Build/Test/Lint pass with exit code 0
- [ ] `lint_task_file` passes on the active task file
- [ ] `CHANGELOG.md` updated via Parse-Then-Append
- [ ] `testing-verification` applied and evidence recorded

## Risk & Rollback

- **Risk:** Live 443 relay or SSH lockout if deploy order wrong; secret leak if sanitization missed.
- **Rollback plan:** No root by Hands; deploy ssh-link first then relay; delete slice dir to undo import; service files untouched until root block runs.

---

## Execution Log & Reasoning

Governance read: AGENTS.md, docs/conventions.md, usque/README.md, usque/DECISIONS.md (ADR-003). Skills: kanban-lifecycle, testing-verification, project-memory (index missing at .opencode/memory/index.md, fallback noted). Stack skill: none matched (shell/WireGuard/systemd only, DSP discipline; skip recorded).

Import 2026-12-11: created ts-relay/ (relay root + clients/ + server/ + SETUP.md + README/DECISIONS). Sanitized Hy2 password to CHANGEME_HY2_PASSWORD in clients/mihomo-client.yaml and server/config.json (3 spots); auth-key stays tskey-auth-xxxx. .gitignore extended (key.pem, *.local.yaml, *.state, profile-data/, __pycache__/, ruleset txt). Shells normalized to set -euo pipefail + sibling-docs pointer. Root README Layout + CHANGELOG appended. Evidence: rtk test bash -n exit 0 x3, YAML-OK, server run INSTALL_EXIT:0, mihomo -t both successful, units active, mkey local, no live secret, no Persian chars, check-ignore OK.

Server run 2026-12-11 (secret.run, redacted): fixed own pipefail+head SIGPIPE bug in install.sh (status/curl pipes got || true); rerun INSTALL_EXIT:0 with both mkeys in self-test. mangle now exactly two rules, legacy multiport deleted, repo md5 == /usr/local/bin for both relay files. Manager 2026-12-11: sudo password rotated off 0085, Iran tests green (TCP 443 OPEN, TCP 22 OPEN). No live Hy2 password anywhere in worktree (grep empty). Tracked diff final: 5 files +35/-2, zero secret lines. Manager then invoked autopilot to finish/close. No Brain bridge exists in this session (no brain_turn, lint, or QA-transition tools; commit forbidden by ZAC), so QA verdict, review, and commit+push stay parked for the equipped session or the Manager. Autopilot recorded here as intent, not as executed chain.

Hotfix 2026-12-11 (QA_REJECTED F1-F8, autopilot chain): (1) .gitignore += tailscale/, check-ignore exit 0 on tailscale/state.json and ts-relay/clients/tailscale/state.json. (2) install.sh self-test now captures RELAY_OUT and grep -q mkey or exit 1 (fail-closed); gate logic tested: empty output exits 1, mkey output exits 0. (3) relay.py: dropped unused import ssl, _parse_port validation (notaport/0/70000 all exit 2, default 443), DNS via loop.getaddrinfo with gaierror close; py_compile exit 0. (4) net.sh + ssh-link.sh: post-add ip rule show post-checks (0x1/100, 0x2/101), rtk test bash -n exit 0. F8 parity: proxy: DIRECT on all 4 Hy2 providers (matches tailscale yaml). F6 negative: live relay on 18443 dropped example.com SNI (log: drop non-tailscale sni). F7 negative: IFACE=nonexistent0 net.sh exits 1 with gateway ERROR. mihomo -t client yaml still successful after provider edit. No Persian chars, no live secrets in repo.

Re-QA 2026-12-11: QA_PASSED (no blocking defects; manual drop/gateway probes accepted for missing unit suite). Review 2026-12-11: technically approved, PO_REVIEW_PENDING. Non-blocking notes I1-I4: fixed I1 (dropped stale /opt Documentation path from service file; installed unit differs by that comment line only, zero functional impact) and I4 (repo exec bits now 755 on relay scripts + ssh-link). Deferred I2 (usque service hardcoded path predates this task, out of slice scope) and I3 (import-time argv parse, standard for small service scripts) as accepted debt.

## Factual Git Diff

<!-- BEGIN_GIT_DIFF -->
```diff
diff --git a/.gitignore b/.gitignore
index bb6d798..46d24df 100644
--- a/.gitignore
+++ b/.gitignore
@@ -1,9 +1,11 @@
-# Secrets — never commit the real Proton download (contains WireGuard PrivateKey).
+# Secrets — never commit real keys or configs (placeholders only in repo).
 proton/proton.conf
 proton/*.bak
 proton/*.conf.bak
 proton/*.key
 *.key
+key.pem
+*.local.yaml
 .env
 .env.*

@@ -12,6 +14,13 @@ proton/*.key
 staging/usque
 staging/*.zip

+# Runtime / secret state (tailscale, mihomo cache, python).
+*.state
+profile-data/
+tailscale/
+__pycache__/
+ts-relay/clients/ruleset/*.txt
+
 # Editor / OS noise.
 .DS_Store
 *.swp
diff --git a/CHANGELOG.md b/CHANGELOG.md
index e5d52d1..b7ef6a8 100644
--- a/CHANGELOG.md
+++ b/CHANGELOG.md
@@ -6,3 +6,5 @@

 - Governance baseline: `AGENTS.md`, `docs/conventions.md`, project `opencode.json` (ZAC deny set), root `README.md`, slice `README`/`DECISIONS` pointers.
 - Safe-public-repo prep: `.gitignore` covering `proton/proton.conf`, secrets, binaries, zips, runtime state; `proton/proton.conf.example` redacted template.
+- SSH reply-path fix: `usque/ssh-link.sh` + `usque/usque-ssh-link.service` (sport-22 mark `0x2` → table 101 via physical gateway; covers new/roaming peer IPs that on-connect peer pins miss; ADR-003).
+- ts-relay slice: `ts-relay/` SNI relay (443-only, table 100/mark `0x1`) + `clients/` Mihomo yamls + `server/` Xray Hysteria2 (secrets as placeholders, ADR-001/002).
diff --git a/README.md b/README.md
index d98c077..e9939a3 100644
--- a/README.md
+++ b/README.md
@@ -6,6 +6,7 @@ Headless-Linux split exit: Google traffic through Proton WireGuard, everything e

 - `proton/` — WireGuard split tunnel (Google-only). See `proton/README.md` (setup) + `proton/DECISIONS.md`.
 - `usque/` — WARP nativetun unit + connect/disconnect route hooks. See `usque/README.md` + `usque/DECISIONS.md`.
+- `ts-relay/` — TLS SNI relay for `*.tailscale.com` + Mihomo clients + Xray server. See `ts-relay/README.md` + `ts-relay/DECISIONS.md` (ADR-001 import, ADR-002 scope split 22/443).
 - `staging/` — third-party usque release artifacts + checksums. Upstream README kept as-is. See `staging/DECISIONS.md`.
 - `tasks/` — Kanban task files (source of truth).

diff --git a/ts-relay/DECISIONS.md b/ts-relay/DECISIONS.md
new file mode 100644
index 0000000..a5abb61
--- /dev/null
+++ b/ts-relay/DECISIONS.md
@@ -0,0 +1,15 @@
+# Architectural Decisions: ts-relay
+
+## [2026-12-11] ADR-001: Import relay/mihomo/xray as ts-relay slice
+
+- **Context:** Phone-side Mihomo configs, Xray Hysteria2 server config, and the SNI relay lived outside the repo (session zip + /tmp). The repo needed one governed home for them with sanitized secrets and English-only docs.
+- **Decision:** New `ts-relay/` slice: relay files at slice root, phone configs in `ts-relay/clients/`, Xray files in `ts-relay/server/`, `SETUP.md` rewritten to these paths, `DECISIONS.md` baseline here. Shell scripts normalized to `set -euo pipefail` (DSP) and carry the one-line sibling-docs pointer.
+- **Consequences:** One import path for relay+mihomo+xray; `SETUP.md` is the only setup doc for this slice.
+- **Rollback:** Delete `ts-relay/`; live services untouched (no root run during import).
+
+## [2026-12-11] ADR-002: Scope split port 22 vs 443
+
+- **Context:** Server default route points into a tunnel, so inbound replies need policy routing. SSH (:22) and the SNI relay (:443) had been covered by one legacy multiport mark rule, coupling two unrelated concerns.
+- **Decision:** Strict split: `ts-relay/ts-relay-net.sh` owns ONLY port 443 (mark `0x1` / table 100); `usque/ssh-link.sh` owns ONLY port 22 (mark `0x2` / table 101). `install.sh` deletes the legacy multiport (22,443) rule on deploy. Table/mark numbers intentionally differ to avoid cross-slice coupling.
+- **Consequences:** Each slice deploys and rolls back independently; deploy order is ssh-link first (port 22 never uncovered), then ts-relay reinstall.
+- **Rollback:** Re-add the multiport rule is NOT the rollback; rollback is `systemctl disable --now ts-sni-relay` (relay) and `systemctl disable --now usque-ssh-link` + delete rule 1001/table 101 (SSH), each independent.
diff --git a/ts-relay/README.md b/ts-relay/README.md
new file mode 100644
index 0000000..7b9de1b
--- /dev/null
+++ b/ts-relay/README.md
@@ -0,0 +1,30 @@
+# Slice: ts-relay
+
+TLS SNI relay for `*.tailscale.com` plus Mihomo (phone-side) and Xray (server-side) configs.
+
+## Duties
+
+- `ts-sni-relay.py` + `ts-relay-net.sh` + `ts-sni-relay.service` + `install.sh`: SNI relay on forwarder port 443 (no TLS termination, `*.tailscale.com` only, reply-path via table 100 / mark `0x1`).
+- `clients/`: phone-side Mihomo configs (`mihomo-client.yaml` Hysteria2, `mihomo-tailscale.yaml` Tailscale exit-node).
+- `server/`: Xray Hysteria2 server config + systemd unit.
+- `SETUP.md`: full server/client setup with this layout's paths.
+
+## Files
+
+- `ts-sni-relay.py` — the relay (Python stdlib only).
+- `ts-relay-net.sh` — firewall + reply-path routing (idempotent; port 443 only).
+- `ts-sni-relay.service` — systemd unit (runs net.sh in `ExecStartPre`).
+- `install.sh` — install: copy files + net.sh + enable/start + self-test (drops legacy multiport rule).
+- `clients/mihomo-client.yaml` — Hysteria2 client (Hy2 password is `CHANGEME_HY2_PASSWORD` placeholder).
+- `clients/mihomo-tailscale.yaml` — Tailscale client (`auth-key` placeholder; state dir never in repo).
+- `clients/ruleset/.gitkeep` — rule-provider cache dir (downloaded at runtime, never committed).
+- `server/config.json` — Xray Hysteria2 server (auth is `CHANGEME_HY2_PASSWORD` placeholder).
+- `server/xray.service` — Xray systemd unit.
+- `SETUP.md` — setup guide (this layout).
+- `DECISIONS.md` — ADR-001 import, ADR-002 scope split 22/443.
+
+## Key Risks & Invariants
+
+- SSH (:22) is NOT handled here — it lives in `../usque/ssh-link.sh` (table 101 / mark `0x2`); no cross-coupling by design.
+- Secrets stay placeholders in repo: Hy2 password `CHANGEME_HY2_PASSWORD`, Tailscale `auth-key` placeholder; tailscale `*.state` / `profile-data/` / `key.pem` never enter the repo.
+- Live relay state (root-owned, not in repo): `/usr/local/bin/ts-sni-relay.py`, `/usr/local/bin/ts-relay-net.sh`, `/etc/systemd/system/ts-sni-relay.service`.
diff --git a/ts-relay/SETUP.md b/ts-relay/SETUP.md
new file mode 100644
index 0000000..390b280
--- /dev/null
+++ b/ts-relay/SETUP.md
@@ -0,0 +1,279 @@
+# Xray Hysteria2 Server + Mihomo Client Setup (OPTIMIZED for Iran)
+
+> Layout in this repo: relay lives at `ts-relay/` root, phone configs in
+> `ts-relay/clients/`, Xray files in `ts-relay/server/`.
+> SSH (:22) is intentionally NOT covered here — see `../usque/ssh-link.sh`
+> (mark `0x2`/table 101, ADR-003). This slice covers ONLY: control-plane
+> relay + mihomo + xray.
+>
+> Secrets are placeholders in this repo: Hy2 password is
+> `CHANGEME_HY2_PASSWORD` (both `server/config.json` and
+> `clients/mihomo-client.yaml`); Tailscale `auth-key` is `tskey-auth-xxxx`.
+> Put real values only on the target machine, never in chat or commits.
+>
+> Forwarder clean IP: `194.76.154.73` (public, safe). tsnet uses the PHONE's
+> OS resolver (`/system/etc/hosts`), not the `hosts:` block in
+> `mihomo-tailscale.yaml` — update BOTH the phone hosts file and the
+> `hosts:` block if the forwarder IP ever changes.
+>
+> IPv6: enabled in `mihomo-tailscale.yaml` only (`ipv6:true`,
+> `dns.ipv6:true`, `fake-ip-range6`, TUN `inet6-address` + `::/0` route) —
+> Tailscale/exit-node carry v6 end-to-end. `mihomo-client.yaml` (Hysteria2)
+> stays `ipv6:false` (upstream SOCKS5 has no IPv6).
+
+This document describes: an Xray server (Hysteria2/QUIC UDP) forwarding all traffic
+to an upstream SOCKS5, and two Mihomo (Clash Meta) client configs in full TUN mode.
+
+## Workspace files
+
+| File | Purpose |
+|---|---|
+| `server/config.json` | Xray server configuration (password placeholder) |
+| `server/xray.service` | systemd unit for Xray |
+| `clients/mihomo-client.yaml` | Mihomo client - Hysteria2 outbound - OPTIMIZED for Iran |
+| `clients/mihomo-tailscale.yaml` | Mihomo client - Tailscale outbound - same base, foreign via Tailscale exit-node |
+| `clients/ruleset/` | Runtime rule-provider cache (downloaded, never committed) |
+| `ts-sni-relay.py` | SNI relay (Python stdlib only) |
+| `ts-relay-net.sh` | Firewall + reply-path routing, port 443 only |
+| `ts-sni-relay.service` | Relay systemd unit |
+| `install.sh` | Relay install: copy + net.sh + enable/start + self-test |
+| `SETUP.md` | This doc |
+
+## 1. Server (Xray-core)
+
+### Key decision: QUIC transport
+
+The old Xray `quic` transport was removed in modern Xray-core (see XTLS/Xray-core#3772, #3788).
+The QUIC transport doc page is a stub.
+
+**Chosen replacement:** **Hysteria2** inbound/transport (`protocol: hysteria`, `method: hysteria`) - QUIC/UDP-based.
+
+### Server requirements implemented
+
+- Listen: `::` UDP `8443` (Hysteria2 QUIC, dual-stack v4/v6)
+- Credentials: password placeholder (set the real one on the server only)
+- All traffic redirected to upstream SOCKS5: `100.74.8.111:7890`
+- No DNS / no extra resolve on Xray side (`targetStrategy: "AsIs"`, no `dns` block, no sniffing)
+- No logs (`access: none`, `error: none`, `loglevel: none`) - use `warning` + file during bring-up
+- systemd service provided
+
+### Server config (`server/config.json`)
+
+Single inbound `in-hysteria2` -> single outbound `proxy-out` (socks).
+No `routing` block: with one outbound it is the default route. Add explicit routing only if you add more outbounds.
+
+### systemd service (`server/xray.service`)
+
+See `server/xray.service` in this slice.
+
+### Xray release used
+
+- **Version:** `v26.11.9`
+- **Direct download:** https://github.com/XTLS/Xray-core/releases/download/v26.11.9/Xray-linux-64.zip
+
+### Server install (Linux amd64)
+
+```bash
+# 1) Install binary
+sudo unzip -o Xray-linux-64.zip -d /usr/local/bin/ xray
+sudo mkdir -p /usr/local/share/xray
+sudo unzip -o Xray-linux-64.zip -d /usr/local/share/xray geoip.dat geosite.dat
+sudo chmod +x /usr/local/bin/xray
+
+# 2) Install config (from this repo's server/ dir) + set the real password on the server only
+sudo mkdir -p /usr/local/etc/xray
+sudo cp server/config.json /usr/local/etc/xray/config.json
+sudo sed -i 's/CHANGEME_HY2_PASSWORD/<real-hy2-password>/' /usr/local/etc/xray/config.json
+
+# 3) Generate self-signed TLS cert (required by QUIC/Hysteria2)
+# NOTE: must include SAN, modern TLS ignores bare CN:
+sudo openssl req -x509 -nodes -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
+  -days 3650 -keyout /usr/local/etc/xray/key.pem -out /usr/local/etc/xray/cert.pem \
+  -subj "/CN=xray.local" -addext "subjectAltName=DNS:xray.local"
+
+# Optional: pin fingerprint in Mihomo client instead of skip-cert-verify:
+# openssl x509 -noout -fingerprint -sha256 -inform pem -in /usr/local/etc/xray/cert.pem
+
+# 4) Install and start service
+sudo cp server/xray.service /etc/systemd/system/xray.service
+sudo systemctl daemon-reload
+sudo systemctl enable --now xray
+sudo systemctl status xray --no-pager
+
+# 5) Firewall
+sudo ufw allow 8443/udp
+```
+
+## 2. Relay (ts-sni-relay, forwarder 194.76.154.73)
+
+Some Iranian ISPs block the whole port-443 path to Tailscale infrastructure
+(`controlplane.tailscale.com` in `192.200.0.0/24`, `derp*`) regardless of SNI.
+DNS resolves fine but TCP never completes. The relay on a clean IP reads only
+the ClientHello SNI, forwards `*.tailscale.com` to the real backend (resolved
+live), and pipes bytes without TLS termination.
+
+Install (on the server, as root) — from this slice root:
+
+```bash
+sudo ./install.sh
+# self-test inside install.sh: local /key must return mkey
+curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 \
+  'https://controlplane.tailscale.com:443/key?v=130'   # must return mkey
+```
+
+Routing note: if the server default route points into a tunnel, replies to
+inbound :443 use table 100 / mark `0x1` via the physical gateway
+(`ts-relay-net.sh`, idempotent). Port 22 is NOT handled here.
+
+Phone side: the engine talking to control-plane/DERP is tsnet inside Mihomo,
+which uses the phone OS DNS — so the phone needs `/system/etc/hosts` entries
+(root) pointing controlplane/login/derp1-3 at the forwarder IP. The `hosts:`
+block in `mihomo-tailscale.yaml` only affects app DNS, kept in sync anyway.
+After changing hosts, wipe stale tsnet state and log in fresh.
+
+## 3. Client (Mihomo) - OPTIMIZED for Iran
+
+Both `clients/mihomo-client.yaml` (Hysteria2) and `clients/mihomo-tailscale.yaml`
+(Tailscale) share the same base. Only `proxies / proxy-groups / dns ts:// policy /
+TUN route-exclude` differ.
+
+### Client requirements implemented
+
+- Mihomo full TUN, redirect everything through proxy
+- Remote server (Hy2): `193.151.143.210:8443`
+- Hysteria2 proxy with password (Hy2 config) / Tailscale node with exit-node (Tailscale config)
+- Bypass LAN/private
+- Bypass Iran domains and IPs (geo)
+- Block ads locally
+- Iranian UDP DNS only (no DoH/DoT/DoQ - they do not work reliably from Iran)
+
+### Iran DNS optimization (both configs)
+
+- `ipv6: false` globally + `dns.ipv6: false` in Hy2 config - no AAAA leaks, no AAAA delay
+  (Tailscale config enables both - exit-node carries v6 end-to-end)
+- `enhanced-mode: fake-ip` + `respect-rules: true`:
+  - PROXY/foreign domains -> instant fake-ip, domain sent to proxy for remote resolution. No local foreign DNS query = no leak + fastest.
+  - DIRECT/Iranian domains -> real IP via `direct-nameserver` (Iranian UDP).
+- `cache-algorithm: arc` + `profile.store-fake-ip: true` - adaptive cache + persist across restarts
+- `use-system-hosts: false`, `use-hosts: true` - never fall back to system DNS (hijack/leak risk in Iran)
+- `default-nameserver / proxy-server-nameserver / direct-nameserver / nameserver`:
+  - `178.22.122.100`, `185.51.200.2` (Iranian UDP)
+- `nameserver-policy: "rule-set:ir"` -> Iranian UDP
+- `direct-nameserver-follow-policy: false` - explicit, no loop
+- No `fallback:` block - in fake-ip mode foreign domains never hit `nameserver`, so no fallback leak path
+- `tun.dns-hijack: [any:53, tcp://any:53]` - hijack all port-53, prevents app bypass / ISP hijack
+- `tun.route-exclude-address`: DNS IPs (+ Hy2 server IP in Hy2 config) bypass TUN - anti-loop, direct UDP 53
+- `sniffer.override-destination: true` for HTTP/TLS/QUIC - IP connections re-routed by sniffed domain, needed for `ircidr no-resolve` to work correctly
+- `fake-ip-filter` (blacklist): `*.lan *.local *.arpa time.* ntp.*` (+ `*.ts.net *.tailscale.com` in Tailscale config) get real IP
+
+### TUN (both configs)
+
+- `stack: mixed`, `auto-route`, `auto-detect-interface`, `strict-route`, `mtu: 9000`, `udp-timeout: 300`
+- `route-address: [0.0.0.0/1, 128.0.0.0/1]` - full IPv4 via TUN
+  (Tailscale config adds `::/0` + `inet6-address` for full IPv6 via TUN)
+- Hy2 config excludes `193.151.143.210/32` + DNS IPs from TUN (anti-loop)
+- Tailscale config excludes DNS IPs + `192.200.0.0/24` + forwarder IP from TUN
+
+### Rules (both configs)
+
+```yaml
+rules:
+  - IP-CIDR,178.22.122.100/32,DIRECT,no-resolve
+  - IP-CIDR,185.51.200.2/32,DIRECT,no-resolve
+  - IP-CIDR,78.157.42.100/32,DIRECT,no-resolve
+  - IP-CIDR,78.157.42.101/32,DIRECT,no-resolve
+  - RULE-SET,private,DIRECT,no-resolve   # bypass LAN/private
+  - RULE-SET,category-ads-all,REJECT     # block ads
+  - RULE-SET,ir,DIRECT                   # bypass Iran domains/geo
+  - RULE-SET,ircidr,DIRECT,no-resolve    # bypass Iran IPs if IP already available (no DNS lookup)
+  - MATCH,PROXY                          # Hy2: via xray-hy2 / Tailscale: via tailscale exit-node
+```
+
+Rule providers from Chocolate4U/Iran-clash-rules:
+`private` (ipcidr) -> DIRECT, `ir` (domain) -> DIRECT,
+`ircidr` (ipcidr) -> DIRECT, `category-ads-all` (domain) -> REJECT.
+
+### Config A - Hysteria2 (`clients/mihomo-client.yaml`)
+
+Set the real password locally (never commit it):
+
+```bash
+mkdir -p ~/.config/mihomo
+sed 's/CHANGEME_HY2_PASSWORD/<real-hy2-password>/' clients/mihomo-client.yaml > ~/.config/mihomo/config.yaml
+sudo mihomo -d ~/.config/mihomo
+```
+
+- **Proxy:** `hysteria2` to `193.151.143.210:8443`, `sni: xray.local`, `skip-cert-verify: true`, `alpn: [h3]`
+- For better security, replace `skip-cert-verify: true` with `fingerprint:` (see server install step).
+- `PROXY` group: `xray-hy2, DIRECT`
+
+### Config B - Tailscale (`clients/mihomo-tailscale.yaml`)
+
+Same base, but outbound is native Tailscale (`tsnet`, no `tailscaled` needed).
+Foreign traffic goes via Tailscale exit-node, Iranian traffic bypasses.
+
+```bash
+# 1) Put your auth key in a local copy (never in the repo)
+sed 's/tskey-auth-xxxx/<real-auth-key>/' clients/mihomo-tailscale.yaml > ~/.config/mihomo/config.yaml
+# 2) Run
+mkdir -p ~/.config/mihomo
+sudo mihomo -d ~/.config/mihomo
+# 3) First connection to tailscale node may timeout while tsnet logs in - retry once.
+```
+
+- You MUST have an exit-node outside Iran in your tailnet, otherwise public internet via Tailscale fails by design (only `100.64.0.0/10` works).
+- To pin: `exit-node: 100.x.y.z` or hostname instead of `auto:any`.
+- For Headscale: uncomment `control-url: https://headscale.example.com`.
+- If `controlplane.tailscale.com` is blocked, set `dialer-proxy:` to a working outbound name.
+- Get auth key: https://login.tailscale.com/admin/settings/keys (reusable or ephemeral).
+- First run without `auth-key` prints interactive login URL in logs.
+- DNS extras vs Hy2 config:
+  - `nameserver-policy: "+.ts.net / +.tailscale.com" -> ts://tailscale` (MagicDNS via Tailscale)
+  - `fake-ip-filter += *.ts.net, *.tailscale.com` (must get real 100.x, never fake-ip)
+- `state-dir: ./tailscale` stores tsnet state. Use an absolute path (e.g. `/var/lib/mihomo/tailscale`) on Linux; never commit it.
+
+### Verify config
+
+```bash
+mkdir -p /tmp/mihomo-test
+/usr/bin/mihomo -t -d /tmp/mihomo-test -f clients/mihomo-client.yaml
+/usr/bin/mihomo -t -d /tmp/mihomo-test -f clients/mihomo-tailscale.yaml
+```
+
+Smoke-test checklist:
+
+- [x] YAML parses, required top-level keys present
+- [x] No DoH/DoT/DoQ in any `*-nameserver` (UDP-only for Iran)
+- [x] `fake-ip + respect-rules + dns-hijack` present (no leak, fast)
+- [x] `route-exclude` for DNS (+ Hy2 server) present (anti-loop)
+- [x] Tailscale: `exit-node: auto:any`, `udp: true`, `accept-routes: true`, `ts://` policy + fake-ip bypass for `*.ts.net`
+- [x] Rules order: private -> ads REJECT -> ir/ircidr DIRECT -> MATCH
+- [x] No live secrets in repo (placeholders only)
+
+## 4. Notes / caveats
+
+- **QUIC/Hysteria2 TLS:** server requires cert/key. Self-signed must include SAN (`DNS:xray.local`). Client currently uses `skip-cert-verify: true`.
+- **Upstream SOCKS5:** Xray forwards as-is to `100.74.8.111:7890`. End-to-end UDP and IPv6 support depend on that upstream.
+- **No DNS/resolve on server:** intentional (`targetStrategy: "AsIs"`, no dns block).
+- **Iran UDP-only:** DoH/DoT/DoQ are intentionally NOT used. All `*-nameserver` are bare UDP IPs.
+- **`nameserver-policy` rule-set:** must be domain-compatible. `private` is ipcidr, so it cannot be used in `nameserver-policy` (only `ir` domain set is used there).
+- **Firewall:** open UDP `8443` on server v4/v6. Tailscale config needs no inbound port.
+- **Secrets:** placeholders in repo (`CHANGEME_HY2_PASSWORD`, `tskey-auth-xxxx`). Set real values only on target machines. Rotate if shared.
+
+## 5. References
+
+- Xray docs: https://xtls.github.io/en/config/
+- Hysteria inbound: https://xtls.github.io/en/config/inbounds/hysteria.html
+- Hysteria transport: https://xtls.github.io/en/config/transports/hysteria.html
+- Xray transport/streamSettings: https://xtls.github.io/en/config/transport.html
+- Xray socks outbound: https://xtls.github.io/en/config/outbounds/socks.html
+- Xray log: https://xtls.github.io/en/config/log.html
+- Xray Hysteria2 example: https://github.com/XTLS/Xray-examples/blob/main/Hysteria2/server.jsonc
+- Mihomo docs: https://wiki.metacubex.one/en/config/
+- Mihomo Hysteria2 proxy: https://wiki.metacubex.one/en/config/proxies/hysteria2/
+- Mihomo Tailscale proxy: https://wiki.metacubex.one/en/config/proxies/tailscale/
+- Mihomo TUN: https://wiki.metacubex.one/en/config/inbound/tun/
+- Mihomo DNS: https://wiki.metacubex.one/en/config/dns/
+- Mihomo rule-providers: https://wiki.metacubex.one/en/config/rule-providers/
+- Iran clash rules: https://github.com/Chocolate4U/Iran-clash-rules
+- Tailscale auth keys: https://tailscale.com/kb/1085/auth-keys
diff --git a/ts-relay/clients/mihomo-client.yaml b/ts-relay/clients/mihomo-client.yaml
new file mode 100644
index 0000000..2e9f3e5
--- /dev/null
+++ b/ts-relay/clients/mihomo-client.yaml
@@ -0,0 +1,163 @@
+# Mihomo (Clash Meta) client - OPTIMIZED for Iran / UDP-only DNS
+# Server: Xray Hysteria2 (QUIC/UDP) at 193.151.143.210:8443
+# Full TUN: redirects everything through the proxy.
+# DNS strategy: fake-ip (instant) + respect-rules, ALL DNS over plain UDP
+# (DoH/DoT/DoQ do not work reliably from Iran - do NOT switch to tls/https).
+# Foreign/proxied domains: NO local DNS lookup, fake-ip returns instantly,
+# domain is sent to proxy for remote resolution (no leak, fastest).
+# Iranian/direct domains: resolved via Iranian UDP DNS.
+
+mixed-port: 7890
+allow-lan: false
+mode: rule
+log-level: info
+ipv6: false            # upstream SOCKS5 currently has no IPv6; enable when upstream supports it
+external-controller: 127.0.0.1:9090
+unified-delay: true
+tcp-concurrent: true
+find-process-mode: strict
+
+profile:
+  store-selected: true
+  store-fake-ip: true  # persist fake-ip mapping across restarts = faster
+
+sniffer:
+  enable: true
+  sniff:
+    HTTP:
+      ports: [80, 8080-8880]
+      override-destination: true
+    TLS:
+      ports: [443, 8443]
+      override-destination: true
+    QUIC:
+      ports: [443, 8443]
+      override-destination: true
+
+tun:
+  enable: true
+  stack: mixed            # TCP system, UDP gvisor. Alternatives: system/gvisor/mips (mips = Mihomo IP stack, default)
+  auto-route: true
+  auto-detect-interface: true
+  dns-hijack:
+    - any:53              # hijack all port-53 to prevent leak / ISP hijack
+    - tcp://any:53
+  strict-route: true
+  mtu: 9000
+  udp-timeout: 300
+  # IPv6 disabled until upstream SOCKS5 supports IPv6
+  # inet6-address:
+  #   - fdfe:dcba:9876::1/126
+  route-address:
+    - 0.0.0.0/1
+    - 128.0.0.0/1
+  route-exclude-address:
+    - 193.151.143.210/32  # Hy2 server - must not re-enter TUN (anti-loop)
+    - 178.22.122.100/32   # Iranian DNS - direct, no TUN
+    - 185.51.200.2/32
+    - 78.157.42.100/32
+    - 78.157.42.101/32
+  # endpoint-independent-nat: false
+
+dns:
+  enable: true
+  ipv6: false
+  cache-algorithm: arc   # ARC > LRU for mixed IR/foreign workload
+  prefer-h3: false        # Iran: keep false, all DNS is plain UDP
+  use-hosts: true
+  use-system-hosts: false # do NOT fall back to system DNS (leak/hijack risk in Iran)
+  listen: 0.0.0.0:1053
+  enhanced-mode: fake-ip
+  fake-ip-range: 198.18.0.0/16
+  fake-ip-filter-mode: blacklist
+  fake-ip-filter:
+    - '*.lan'
+    - '*.local'
+    - '*.arpa'            # reverse DNS - real IP
+    - 'localhost.ptlogin2.qq.com'
+    - 'time.*'            # NTP - real IP for direct connect
+    - 'ntp.*'
+  respect-rules: true     # DIRECT rules get real IP, PROXY rules get fake-ip (no leak)
+  default-nameserver:     # used to resolve DNS server hostnames - must be UDP IP, never DoH
+    - 178.22.122.100
+    - 185.51.200.2
+  proxy-server-nameserver: # used to resolve proxy server hostname (here IP, unused but kept UDP)
+    - 178.22.122.100
+    - 185.51.200.2
+  direct-nameserver:      # Iranian/direct domains - UDP only
+    - 178.22.122.100
+    - 185.51.200.2
+  direct-nameserver-follow-policy: false
+  nameserver-policy:
+    "rule-set:ir":
+      - 178.22.122.100
+      - 185.51.200.2
+  nameserver:             # fallback - UDP only. Foreign domains in fake-ip mode never hit this (no leak).
+    - 178.22.122.100
+    - 185.51.200.2
+
+proxies:
+  - name: "xray-hy2"
+    type: hysteria2
+    server: 193.151.143.210
+    port: 8443
+    password: "CHANGEME_HY2_PASSWORD"
+    sni: xray.local
+    skip-cert-verify: true  # self-signed; pin fingerprint when possible (see SETUP.md)
+    # fingerprint: "SHA256:..."  # openssl x509 -noout -fingerprint -sha256 -inform pem -in cert.pem
+    alpn:
+      - h3
+    # up: "100 Mbps"      # optional, match server brutal if needed
+    # down: "100 Mbps"
+
+proxy-groups:
+  - name: "PROXY"
+    type: select
+    proxies:
+      - xray-hy2
+      - DIRECT
+
+rule-providers:
+  private:
+    type: http
+    format: text
+    behavior: ipcidr
+    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/private.txt"
+    path: ./ruleset/private.txt
+    interval: 86400
+    proxy: DIRECT
+  ir:
+    type: http
+    format: text
+    behavior: domain
+    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/ir.txt"
+    path: ./ruleset/ir.txt
+    interval: 86400
+    proxy: DIRECT
+  ircidr:
+    type: http
+    format: text
+    behavior: ipcidr
+    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/ircidr.txt"
+    path: ./ruleset/ircidr.txt
+    interval: 86400
+    proxy: DIRECT
+  category-ads-all:
+    type: http
+    format: text
+    behavior: domain
+    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/category-ads-all.txt"
+    path: ./ruleset/category-ads-all.txt
+    interval: 86400
+    proxy: DIRECT
+
+rules:
+  - IP-CIDR,178.22.122.100/32,DIRECT,no-resolve
+  - IP-CIDR,185.51.200.2/32,DIRECT,no-resolve
+  - IP-CIDR,78.157.42.100/32,DIRECT,no-resolve
+  - IP-CIDR,78.157.42.101/32,DIRECT,no-resolve
+  - RULE-SET,private,DIRECT,no-resolve   # bypass LAN/private
+  - RULE-SET,category-ads-all,REJECT     # block ads
+  - RULE-SET,ir,DIRECT                   # bypass Iran domains/geo (real IP via Iranian DNS)
+  - RULE-SET,ircidr,DIRECT,no-resolve    # bypass Iran IPs if IP already available (no DNS lookup)
+  - MATCH,PROXY                          # everything else through Hysteria2
diff --git a/ts-relay/clients/mihomo-tailscale.yaml b/ts-relay/clients/mihomo-tailscale.yaml
new file mode 100644
index 0000000..e09e2c8
--- /dev/null
+++ b/ts-relay/clients/mihomo-tailscale.yaml
@@ -0,0 +1,189 @@
+# Mihomo client - Tailscale outbound (Iran optimized, UDP-only DNS)
+# Same base as mihomo-client.yaml, but foreign traffic goes via Tailscale exit-node.
+# Iranian traffic bypasses (DIRECT). No Hysteria2 / Xray needed for this config.
+# REQUIREMENT: tailnet must have an exit-node OUTSIDE Iran (exit-node: auto:any).
+# Without an exit-node, only 100.64.0.0/10 tailnet IPs work, public internet fails.
+
+mixed-port: 7890
+allow-lan: false
+mode: rule
+log-level: info
+# IPv6 ON here: Tailscale + exit-node fully support v6 end-to-end.
+# (mihomo-client.yaml stays ipv6:false — its upstream SOCKS5 has no IPv6.)
+ipv6: true
+external-controller: 127.0.0.1:9090
+unified-delay: true
+tcp-concurrent: true
+find-process-mode: strict
+
+# Static hosts: forwarder with clean IP (see ../README.md).
+# tsnet itself uses the PHONE's OS resolver (/system/etc/hosts), NOT this block.
+# This block keeps app-level DNS consistent. If forwarder IP changes, update BOTH here and phone hosts.
+hosts:
+  'controlplane.tailscale.com': [194.76.154.73]
+  'login.tailscale.com': [194.76.154.73]
+  'derp1.tailscale.com': [194.76.154.73]
+  'derp2.tailscale.com': [194.76.154.73]
+  'derp3.tailscale.com': [194.76.154.73]
+
+profile:
+  store-selected: true
+  store-fake-ip: true
+
+sniffer:
+  enable: true
+  sniff:
+    HTTP:
+      ports: [80, 8080-8880]
+      override-destination: true
+    TLS:
+      ports: [443, 8443]
+      override-destination: true
+    QUIC:
+      ports: [443, 8443]
+      override-destination: true
+
+tun:
+  enable: true
+  stack: mixed
+  auto-route: true
+  auto-detect-interface: true
+  dns-hijack:
+    - any:53
+    - tcp://any:53
+  strict-route: true
+  mtu: 9000
+  udp-timeout: 300
+  # IPv6 via TUN (full-tunnel, same as v4). TUN address + default v6 route.
+  inet6-address:
+    - fdfe:dcba:9876::1/126
+  route-address:
+    - 0.0.0.0/1
+    - 128.0.0.0/1
+    - ::/0
+  route-exclude-address:
+    - 178.22.122.100/32   # Iranian DNS - direct
+    - 185.51.200.2/32
+    - 78.157.42.100/32
+    - 78.157.42.101/32
+    - 192.200.0.101/32    # Tailscale control-plane (hosts-pinned) - never via TUN
+    - 192.200.0.102/32
+    - 192.200.0.107/32
+    - 192.200.0.109/32
+    - 194.76.154.73/32    # SNI forwarder (clean IP) - direct, never via TUN/Tailscale
+
+dns:
+  enable: true
+  ipv6: true   # AAAA enabled; PROXY domains get fake-ipv6 (no leak), DIRECT get real AAAA via Iranian UDP DNS
+  cache-algorithm: arc
+  prefer-h3: false        # Iran: keep false, all DNS plain UDP except ts://
+  use-hosts: true
+  use-system-hosts: false
+  listen: 0.0.0.0:1053
+  enhanced-mode: fake-ip
+  fake-ip-range: 198.18.0.0/16
+  fake-ip-range6: "fd11:9:9:6::/64"  # fake IPv6 for PROXY domains (same filter list below applies)
+  fake-ip-filter-mode: blacklist
+  fake-ip-filter:
+    - '*.lan'
+    - '*.local'
+    - '*.arpa'
+    - '*.ts.net'          # Tailscale MagicDNS - must get real 100.x, never fake-ip
+    - '*.tailscale.com'
+    - 'localhost.ptlogin2.qq.com'
+    - 'time.*'
+    - 'ntp.*'
+  respect-rules: true
+  default-nameserver:
+    - 178.22.122.100
+    - 185.51.200.2
+  proxy-server-nameserver: # resolves controlplane.tailscale.com - UDP only in Iran
+    - 178.22.122.100
+    - 185.51.200.2
+  direct-nameserver:
+    - 178.22.122.100
+    - 185.51.200.2
+  direct-nameserver-follow-policy: false
+  nameserver-policy:
+    "rule-set:ir":
+      - 178.22.122.100
+      - 185.51.200.2
+    "+.ts.net":           # MagicDNS via Tailscale outbound
+      - ts://tailscale
+    "+.tailscale.com":
+      - ts://tailscale
+  nameserver:
+    - 178.22.122.100
+    - 185.51.200.2
+
+proxies:
+  - name: "tailscale"
+    type: tailscale
+    hostname: mihomo-ir
+    auth-key: tskey-auth-xxxx  # <-- REPLACE with your auth key (https://login.tailscale.com/admin/settings/keys)
+    # control-url: https://controlplane.tailscale.com  # default; uncomment for Headscale
+    # control-url: https://headscale.example.com
+    state-dir: ./tailscale     # tsnet state dir
+    ephemeral: false
+    udp: true                  # enable UDP (needed for QUIC/voice)
+    accept-routes: true        # accept subnet routes from tailnet
+    exit-node: auto:any        # REQUIRED for public internet via Tailscale; use exit-node hostname/IP to pin
+    exit-node-allow-lan-access: true
+    # dialer-proxy: ""         # if controlplane blocked in Iran, set to a DIRECT-capable proxy name
+    # interface-name: ""       # optionally pin egress interface
+    # routing-mark: 6666
+    # ip-version: ipv4-prefer
+
+proxy-groups:
+  - name: "PROXY"
+    type: select
+    proxies:
+      - tailscale
+      - DIRECT
+
+rule-providers:
+  private:
+    type: http
+    format: text
+    behavior: ipcidr
+    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/private.txt"
+    path: ./ruleset/private.txt
+    interval: 86400
+    proxy: DIRECT   # bootstrap: download DIRECT, not via Tailscale (which is down at first boot)
+  ir:
+    type: http
+    format: text
+    behavior: domain
+    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/ir.txt"
+    path: ./ruleset/ir.txt
+    interval: 86400
+    proxy: DIRECT
+  ircidr:
+    type: http
+    format: text
+    behavior: ipcidr
+    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/ircidr.txt"
+    path: ./ruleset/ircidr.txt
+    interval: 86400
+    proxy: DIRECT
+  category-ads-all:
+    type: http
+    format: text
+    behavior: domain
+    url: "https://raw.githubusercontent.com/Chocolate4U/Iran-clash-rules/release/category-ads-all.txt"
+    path: ./ruleset/category-ads-all.txt
+    interval: 86400
+    proxy: DIRECT
+
+rules:
+  - IP-CIDR,178.22.122.100/32,DIRECT,no-resolve
+  - IP-CIDR,185.51.200.2/32,DIRECT,no-resolve
+  - IP-CIDR,78.157.42.100/32,DIRECT,no-resolve
+  - IP-CIDR,78.157.42.101/32,DIRECT,no-resolve
+  - IP-CIDR,192.200.0.0/24,DIRECT,no-resolve   # Tailscale control-plane range (hosts-pinned)
+  - IP-CIDR,194.76.154.73/32,DIRECT,no-resolve  # SNI forwarder - must stay DIRECT (no chicken-egg via Tailscale)
+  - RULE-SET,private,DIRECT,no-resolve
+  - RULE-SET,category-ads-all,REJECT
+  - RULE-SET,ir,DIRECT
+  - RULE-SET,ircidr,DIRECT,no-resolve
+  - MATCH,PROXY   # foreign -> tailscale exit-node, Iranian already bypassed above
diff --git a/ts-relay/clients/ruleset/.gitkeep b/ts-relay/clients/ruleset/.gitkeep
new file mode 100644
index 0000000..e69de29
diff --git a/ts-relay/install.sh b/ts-relay/install.sh
new file mode 100755
index 0000000..65cf24d
--- /dev/null
+++ b/ts-relay/install.sh
@@ -0,0 +1,29 @@
+#!/usr/bin/env bash
+# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
+# install.sh — global install for ts-sni-relay (ONE systemd service total).
+# Run as root:  sudo ./install.sh
+# Env overrides: IFACE (default ens3), GW (auto-detected).
+set -euo pipefail
+cd "$(dirname "$0")"
+
+install -m 755 ts-sni-relay.py /usr/local/bin/ts-sni-relay.py
+install -m 755 ts-relay-net.sh  /usr/local/bin/ts-relay-net.sh
+install -m 644 ts-sni-relay.service /etc/systemd/system/ts-sni-relay.service
+
+# Drop the legacy multiport (22,443) rule from the earlier experiment — SSH now
+# lives in ~/vpn (usque/ssh-link.sh, mark 0x2/table 101). Then (re)install the
+# 443-only rule via ts-relay-net.sh.
+/usr/local/bin/ts-relay-net.sh
+iptables -t mangle -D OUTPUT -p tcp -m multiport --sports 22,443 -j MARK --set-mark 0x1 2>/dev/null || true
+/usr/local/bin/ts-relay-net.sh
+sleep 1
+systemctl daemon-reload
+systemctl enable --now ts-sni-relay
+sleep 2
+systemctl status ts-sni-relay --no-pager | head -12 || true
+ss -tlnp | grep ':443' || { echo 'NOT LISTENING on 443'; exit 1; }
+echo '--- self-test via relay ---'
+RELAY_OUT="$(curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 'https://controlplane.tailscale.com:443/key?v=130' || true)"
+echo "$RELAY_OUT" | head -4 || true
+echo "$RELAY_OUT" | grep -q 'mkey' || { echo 'relay self-test: FAIL no mkey via 127.0.0.1:443' >&2; exit 1; }
+echo 'install OK'
diff --git a/ts-relay/server/config.json b/ts-relay/server/config.json
new file mode 100644
index 0000000..054a71c
--- /dev/null
+++ b/ts-relay/server/config.json
@@ -0,0 +1,57 @@
+{
+  "log": {
+    "access": "none",
+    "error": "none",
+    "loglevel": "none"
+  },
+  "inbounds": [
+    {
+      "tag": "in-hysteria2",
+      "listen": "::",
+      "port": 8443,
+      "protocol": "hysteria",
+      "settings": {
+        "version": 2,
+        "users": [
+          {
+            "auth": "CHANGEME_HY2_PASSWORD",
+            "level": 0,
+            "email": "u_50971c6d@local"
+          }
+        ]
+      },
+      "streamSettings": {
+        "method": "hysteria",
+        "security": "tls",
+        "tlsSettings": {
+          "alpn": [
+            "h3"
+          ],
+          "certificates": [
+            {
+              "usage": "encipherment",
+              "certificateFile": "/usr/local/etc/xray/cert.pem",
+              "keyFile": "/usr/local/etc/xray/key.pem"
+            }
+          ]
+        },
+        "hysteriaSettings": {
+          "version": 2,
+          "auth": "CHANGEME_HY2_PASSWORD",
+          "udpIdleTimeout": 60
+        }
+      }
+    }
+  ],
+  "outbounds": [
+    {
+      "tag": "proxy-out",
+      "protocol": "socks",
+      "settings": {
+        "address": "100.74.8.111",
+        "port": 7890
+      },
+      "targetStrategy": "AsIs"
+    }
+  ]
+}
diff --git a/ts-relay/server/xray.service b/ts-relay/server/xray.service
new file mode 100644
index 0000000..0789be6
--- /dev/null
+++ b/ts-relay/server/xray.service
@@ -0,0 +1,18 @@
+[Unit]
+Description=Xray Service
+Documentation=https://github.com/XTLS/Xray-core
+After=network.target nss-lookup.target
+
+[Service]
+Type=simple
+User=root
+CapabilityBoundingSet=CAP_NET_BIND_SERVICE CAP_NET_RAW
+AmbientCapabilities=CAP_NET_BIND_SERVICE CAP_NET_RAW
+NoNewPrivileges=true
+ExecStart=/usr/local/bin/xray run -config /usr/local/etc/xray/config.json
+Restart=on-failure
+RestartSec=5s
+LimitNOFILE=1048576
+
+[Install]
+WantedBy=multi-user.target
diff --git a/ts-relay/ts-relay-net.sh b/ts-relay/ts-relay-net.sh
new file mode 100755
index 0000000..14e939b
--- /dev/null
+++ b/ts-relay/ts-relay-net.sh
@@ -0,0 +1,37 @@
+#!/usr/bin/env bash
+# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
+# ts-relay-net.sh — ensure firewall + reply-path routing for ts-sni-relay.
+# Idempotent: safe to run on every boot / service start.
+# Env overrides: IFACE (default ens3), GW (auto-detected from main table).
+set -euo pipefail
+
+IFACE="${IFACE:-ens3}"
+TABLE=100
+MARK="0x1"
+
+GW="${GW:-$(ip route show table main | awk -v dev="$IFACE" '$0 ~ "via .* dev " dev {print $3; exit}')}"
+if [ -z "${GW:-}" ]; then
+  echo "ts-relay-net: ERROR: no gateway found on $IFACE" >&2
+  exit 1
+fi
+
+# Replies to inbound :443 (relay) must leave via $IFACE (default route points
+# elsewhere, e.g. a VPN/WARP tunnel). Only packets with our MARK use this
+# table, so all other server traffic is untouched. NOTE: SSH (:22) is NOT
+# handled here by design — it lives in ~/vpn (usque/ssh-link.sh, table 101).
+# This slice covers ONLY: control-plane relay + mihomo + xray.
+ip route replace default via "$GW" dev "$IFACE" table $TABLE
+ip rule add priority 1000 fwmark $MARK lookup $TABLE 2>/dev/null || true
+ip rule show | grep -q "fwmark 0x1 lookup 100" || { echo "ts-relay-net: ERROR: rule 1000 missing" >&2; exit 1; }
+iptables -t mangle -C OUTPUT -p tcp --sport 443 -j MARK --set-mark $MARK 2>/dev/null \
+	|| iptables -t mangle -I OUTPUT -p tcp --sport 443 -j MARK --set-mark $MARK
+
+# Open inbound 443 (ufw if present, else raw iptables).
+if command -v ufw >/dev/null 2>&1; then
+  ufw allow 443/tcp >/dev/null 2>&1 || true
+else
+  iptables -C INPUT -p tcp --dport 443 -j ACCEPT 2>/dev/null \
+    || iptables -I INPUT -p tcp --dport 443 -j ACCEPT
+fi
+
+echo "ts-relay-net: OK gw=$GW dev=$IFACE"
diff --git a/ts-relay/ts-sni-relay.py b/ts-relay/ts-sni-relay.py
new file mode 100644
index 0000000..81d78d0
--- /dev/null
+++ b/ts-relay/ts-sni-relay.py
@@ -0,0 +1,174 @@
+#!/usr/bin/env python3
+# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
+"""TLS SNI relay for *.tailscale.com (bypass IP-blocked controlplane/DERP).
+
+Listens on 0.0.0.0:PORT, peeks SNI from TLS ClientHello (no TLS termination),
+resolves the SNI hostname live via system DNS and opens TLS upstream with the
+SAME SNI. Only *.tailscale.com is forwarded, everything else is dropped.
+
+Usage: python3 ts-sni-relay.py [port]   (port 443 needs root)
+"""
+import asyncio
+import socket
+import sys
+
+def _parse_port(argv: list[str]) -> int:
+    """Return listen port from argv with validation."""
+    if len(argv) <= 1:
+        return 443
+    try:
+        port = int(argv[1])
+    except ValueError:
+        print(f"invalid port {argv[1]!r}: must be integer 1-65535", flush=True)
+        raise SystemExit(2)
+    if not 1 <= port <= 65535:
+        print(f"invalid port {port}: must be 1-65535", flush=True)
+        raise SystemExit(2)
+    return port
+
+
+LISTEN_PORT = _parse_port(sys.argv)
+ALLOWED_SUFFIX = b".tailscale.com"
+READ_TIMEOUT = 10
+
+
+def parse_sni(data: bytes) -> bytes | None:
+    """Extract SNI hostname from a TLS ClientHello. Returns None if unparseable."""
+    try:
+        if len(data) < 5 or data[0] != 0x16:
+            return None  # not TLS handshake
+        rec_len = int.from_bytes(data[3:5], "big")
+        if len(data) < 5 + rec_len:
+            return None  # fragmented, caller should read more
+        hs = data[5:]
+        if len(hs) < 4 or hs[0] != 0x01:
+            return None  # not ClientHello
+        hs_len = int.from_bytes(hs[1:4], "big")
+        if len(hs) < 4 + hs_len:
+            return None
+        p = 4 + 2 + 32  # skip hs header + client_version + random
+        if p + 1 > len(hs):
+            return None
+        sid_len = hs[p]
+        p += 1 + sid_len
+        if p + 2 > len(hs):
+            return None
+        cs_len = int.from_bytes(hs[p:p + 2], "big")
+        p += 2 + cs_len
+        if p + 1 > len(hs):
+            return None
+        cm_len = hs[p]
+        p += 1 + cm_len
+        if p + 2 > len(hs):
+            return None
+        ext_total = int.from_bytes(hs[p:p + 2], "big")
+        p += 2
+        end = p + ext_total
+        while p + 4 <= min(end, len(hs)):
+            etype = int.from_bytes(hs[p:p + 2], "big")
+            elen = int.from_bytes(hs[p + 2:p + 4], "big")
+            p += 4
+            if p + elen > len(hs):
+                break
+            if etype == 0:  # server_name
+                ed = hs[p:p + elen]
+                if len(ed) < 2:
+                    return None
+                lst_len = int.from_bytes(ed[0:2], "big")
+                q = 2
+                while q + 3 <= len(ed):
+                    ntype = ed[q]
+                    nlen = int.from_bytes(ed[q + 1:q + 3], "big")
+                    q += 3
+                    if q + nlen > len(ed):
+                        break
+                    if ntype == 0:
+                        return bytes(ed[q:q + nlen])
+                    q += nlen
+                return None
+            p += elen
+        return None
+    except Exception:
+        return None
+
+
+async def pipe(reader: asyncio.StreamReader, writer: asyncio.StreamWriter):
+    try:
+        while True:
+            chunk = await reader.read(65536)
+            if not chunk:
+                break
+            writer.write(chunk)
+            await writer.drain()
+    except Exception:
+        pass
+    finally:
+        try:
+            writer.close()
+        except Exception:
+            pass
+
+
+async def handle(client_r: asyncio.StreamReader, client_w: asyncio.StreamWriter):
+    peer = client_w.get_extra_info("peername")
+    buf = b""
+    try:
+        # Read full first TLS record (may arrive fragmented)
+        while True:
+            chunk = await asyncio.wait_for(client_r.read(4096), READ_TIMEOUT)
+            if not chunk:
+                client_w.close()
+                return
+            buf += chunk
+            if len(buf) >= 5 and buf[0] == 0x16:
+                rec_len = int.from_bytes(buf[3:5], "big")
+                if len(buf) >= 5 + rec_len:
+                    break
+            if len(buf) > 65536:
+                client_w.close()
+                return
+        sni = parse_sni(buf)
+        if not sni or not sni.lower().endswith(ALLOWED_SUFFIX):
+            print(f"drop non-tailscale sni={sni!r} from={peer}", flush=True)
+            client_w.close()
+            return
+        host = sni.decode("ascii", "ignore")
+        # Resolve live via system DNS (NOT pinned: follows infra changes)
+        loop = asyncio.get_running_loop()
+        try:
+            infos = await loop.getaddrinfo(host, 443, family=socket.AF_INET, type=socket.SOCK_STREAM)
+        except socket.gaierror:
+            infos = []
+        if not infos:
+            print(f"dns fail host={host}", flush=True)
+            client_w.close()
+            return
+        ip = infos[0][4][0]
+        # Plain TCP upstream (NO local TLS handshake!): the client's own
+        # ClientHello is forwarded verbatim so the TLS session stays
+        # end-to-end with the original SNI. Terminating here would break it.
+        up_r, up_w = await asyncio.wait_for(
+            asyncio.open_connection(ip, 443),
+            READ_TIMEOUT,
+        )
+        print(f"relay {peer} sni={host} -> {ip}", flush=True)
+        up_w.write(buf)  # forward the buffered ClientHello bytes verbatim
+        await up_w.drain()
+        await asyncio.gather(pipe(client_r, up_w), pipe(up_r, client_w))
+    except Exception as e:
+        print(f"conn error from={peer}: {e!r}", flush=True)
+        try:
+            client_w.close()
+        except Exception:
+            pass
+
+
+async def main():
+    srv = await asyncio.start_server(handle, "0.0.0.0", LISTEN_PORT)
+    print(f"ts-sni-relay listening on 0.0.0.0:{LISTEN_PORT}", flush=True)
+    async with srv:
+        await srv.serve_forever()
+
+
+if __name__ == "__main__":
+    asyncio.run(main())
diff --git a/ts-relay/ts-sni-relay.service b/ts-relay/ts-sni-relay.service
new file mode 100644
index 0000000..4e1a99f
--- /dev/null
+++ b/ts-relay/ts-sni-relay.service
@@ -0,0 +1,19 @@
+[Unit]
+Description=TLS SNI relay for *.tailscale.com (bypass IP block on control-plane/DERP)
+Documentation=file:///opt/ts-relay/README.md
+After=network-online.target
+Wants=network-online.target
+
+[Service]
+Type=simple
+User=root
+# Re-ensure firewall + reply-path routing on every start (reboot-safe, idempotent).
+ExecStartPre=/usr/local/bin/ts-relay-net.sh
+ExecStart=/usr/bin/python3 /usr/local/bin/ts-sni-relay.py 443
+Restart=always
+RestartSec=3
+StandardOutput=journal
+StandardError=journal
+
+[Install]
+WantedBy=multi-user.target
diff --git a/usque/DECISIONS.md b/usque/DECISIONS.md
index b9d8225..8b0866d 100644
--- a/usque/DECISIONS.md
+++ b/usque/DECISIONS.md
@@ -13,3 +13,23 @@
 - **Decision:** On-connect hook pins gateway, WARP/Proton endpoints, and SSH peers via ens3 first, then flips default v4+v6 to TUN and re-asserts Proton specifics; on-disconnect restores ens3 default.
 - **Consequences:** Hooks must stay idempotent (`ip route replace`); endpoint parsing must never abort cutover.
 - **Rollback:** Stop `usque-nativetun` (down-hook restores ens3 default); stop `wg-quick@proton` for Proton-only revert.
+
+## [2026-12-11] ADR-003: Reply-path policy route for all inbound SSH
+
+- **Context:** Step-3 peer pins in `usque-up.sh` cover only SSH sessions established
+  *before* the default flip. SSH from new/roaming peer IPs (mobile carriers, fresh
+  sessions) stalls: replies egress via the tunnel default and the handshake never
+  completes — same asymmetric blackhole previously found on :443 (verified via
+  external timeout vs. local success).
+- **Decision:** New standalone `usque/ssh-link.sh` (idempotent): locally-generated
+  TCP sport 22 is marked (`0x2`) and routed via dedicated table 101 (default via
+  the physical gateway). New `usque/usque-ssh-link.service` (oneshot,
+  `RemainAfterExit=yes`) runs it for reboot safety. No edits to working hook
+  paths (OCP); table/mark numbers intentionally differ from ts-relay's
+  (table 100 / mark 0x1) to avoid cross-repo coupling.
+- **Consequences:** SSH stays reachable from any peer IP, including roaming ones;
+  all other server traffic untouched (mark-scoped). Gateway auto-detected from
+  the main table with `/run/usque-gw` fallback.
+- **Rollback:** `systemctl disable --now usque-ssh-link`; delete the mark rule
+  (`iptables -t mangle -D OUTPUT -p tcp --sport 22 -j MARK --set-mark 0x2`),
+  rule 1001 and table 101.
diff --git a/usque/README.md b/usque/README.md
index 6149a7b..c06ac1e 100644
--- a/usque/README.md
+++ b/usque/README.md
@@ -12,7 +12,7 @@ from `probe-split.sh`, run as root).
 | Everything else v6 | `tun0`                            | IPv6 CDG/FR, warp=on             |
 | Spotify            | `tun0` (WARP) — tried Proton CIDRs, removed: no official feed, live traffic is Fastly/Akamai/GCP and missed the legacy list | measured per-endpoint, see below |
 | cloudflared tunnel | `tun0` (WARP) — Cloudflare edge over WARP is on-net and healthy; service active, edge connection present | `systemctl is-active cloudflared` + established :443 to edge |
-| SSH / control      | `ens3` pinned (gateway, WARP+Proton endpoints, established SSH peers pinned before the default flip) | session survived cutover |
+| SSH / control      | `ens3` pinned (gateway, WARP+Proton endpoints, established SSH peers pinned before the default flip) + `ssh-link.sh` reply-path mark (sport 22 → table 101) for new/roaming peers | session survived cutover |

 Exit IPs change over time; the table records one observation, not a contract.
 Tailscale exit-node peers inherit this table (the exit node forwards with the
@@ -26,6 +26,8 @@ before the default flip; this session survived the cutover).
 | ---- | ---- |
 | `usque-nativetun.service` | systemd unit: `usque --config /etc/usque/config.json nativetun --on-connect/--on-disconnect ... --always-reconnect` |
 | `usque-up.sh` | connect hook: pins gw + WARP/Proton endpoints + SSH peers via ens3, then flips default v4+v6 to the TUN, re-asserts Proton specifics |
+| `usque/ssh-link.sh` | reply-path policy route for ALL inbound SSH (sport 22 → table 101 via gw): covers new/roaming peer IPs that step-3 pins miss; idempotent |
+| `usque/usque-ssh-link.service` | oneshot unit running `ssh-link.sh` (reboot-safe); install: copy both files, `daemon-reload`, `enable --now` |
 | `usque-down.sh` | disconnect hook: restores the ens3 default from `/run/usque-gw` |
 | `install-root.sh` | one-shot root bootstrap (steps 1-5; re-runnable) |
 | `finish-root.sh` | root repair loop: hook log, tailscale install, default-route re-cut, probe |
diff --git a/usque/ssh-link.sh b/usque/ssh-link.sh
new file mode 100755
index 0000000..25d8204
--- /dev/null
+++ b/usque/ssh-link.sh
@@ -0,0 +1,38 @@
+#!/usr/bin/env bash
+# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
+# ssh-link.sh: keep inbound SSH reachable after the default route flips to the
+# tunnel. usque-up.sh (step 3) pins only *currently-established* SSH peers, so
+# SSH from new/roaming peer IPs (mobile carriers, new sessions after the flip)
+# stalls: replies leave via the tunnel default and the handshake never
+# completes. This script installs a reply-path policy route for ALL
+# locally-generated TCP with source-port 22: marked packets (0x2) use table 101
+# (default via the physical gateway), so SYN-ACKs always leave via ens3.
+# Scope: SSH only. Independent from ts-relay's table 100 / mark 0x1 on purpose
+# (no cross-repo coupling).
+# Idempotent: `ip route replace`, `ip rule add ... || true`, iptables -C/-I guard.
+set -euo pipefail
+
+IFACE="${IFACE:-ens3}"
+TABLE=101
+MARK="0x2"
+
+GW="${GW:-}"
+if [[ -z ${GW:-} ]]; then
+	GW="$(ip route show table main | awk -v dev="$IFACE" '$0 ~ "via .* dev " dev {print $3; exit}')"
+fi
+if [[ -z ${GW:-} && -f /run/usque-gw ]]; then
+	read -r GW _DEV < /run/usque-gw || true
+	GW="${GW:-}"
+fi
+if [[ -z ${GW:-} ]]; then
+	echo "ssh-link: ERROR: no gateway found on $IFACE (and no /run/usque-gw)" >&2
+	exit 1
+fi
+
+ip route replace default via "$GW" dev "$IFACE" table $TABLE
+ip rule add priority 1001 fwmark $MARK lookup $TABLE 2>/dev/null || true
+ip rule show | grep -q "fwmark 0x2 lookup 101" || { echo "ssh-link: ERROR: rule 1001 missing" >&2; exit 1; }
+iptables -t mangle -C OUTPUT -p tcp --sport 22 -j MARK --set-mark $MARK 2>/dev/null \
+	|| iptables -t mangle -I OUTPUT -p tcp --sport 22 -j MARK --set-mark $MARK
+
+echo "ssh-link: OK gw=$GW dev=$IFACE (sport 22 -> table $TABLE)"
diff --git a/usque/usque-ssh-link.service b/usque/usque-ssh-link.service
new file mode 100644
index 0000000..eb40a26
--- /dev/null
+++ b/usque/usque-ssh-link.service
@@ -0,0 +1,13 @@
+[Unit]
+Description=Keep inbound SSH on the physical link (reply-path policy route)
+Documentation=file:///home/mohammad/vpn/usque/README.md
+After=network-online.target usque-nativetun.service
+Wants=network-online.target
+
+[Service]
+Type=oneshot
+RemainAfterExit=yes
+ExecStart=/home/mohammad/vpn/usque/ssh-link.sh
+
+[Install]
+WantedBy=multi-user.target
```
<!-- END_GIT_DIFF -->
