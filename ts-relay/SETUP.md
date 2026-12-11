# Xray Hysteria2 Server + Mihomo Client Setup (OPTIMIZED for Iran)

> Layout in this repo: relay lives at `ts-relay/` root, phone configs in
> `ts-relay/clients/`, Xray files in `ts-relay/server/`.
> SSH (:22) is intentionally NOT covered here — see `../usque/ssh-link.sh`
> (mark `0x2`/table 101, ADR-003). This slice covers ONLY: control-plane
> relay + mihomo + xray.
>
> Secrets are placeholders in this repo: Hy2 password is
> `CHANGEME_HY2_PASSWORD` (both `server/config.json` and
> `clients/mihomo-client.yaml`); Tailscale `auth-key` is `tskey-auth-xxxx`.
> Put real values only on the target machine, never in chat or commits.
>
> Forwarder clean IP: `194.76.154.73` (public, safe). tsnet uses the PHONE's
> OS resolver (`/system/etc/hosts`), not the `hosts:` block in
> `mihomo-tailscale.yaml` — update BOTH the phone hosts file and the
> `hosts:` block if the forwarder IP ever changes.
>
> IPv6: enabled in `mihomo-tailscale.yaml` only (`ipv6:true`,
> `dns.ipv6:true`, `fake-ip-range6`, TUN `inet6-address` + `::/0` route) —
> Tailscale/exit-node carry v6 end-to-end. `mihomo-client.yaml` (Hysteria2)
> stays `ipv6:false` (upstream SOCKS5 has no IPv6).
> If the client machine itself has no IPv6 on any interface (common on
> v4-only LANs and carriers), Mihomo disables the TUN v6 address at
> startup — the log shows `Meta([198.18.0.0/30],[])` and AAAA queries
> return NODATA. Force it on (exit node supplies real v6 upstream):
> `sudo SKIP_SYSTEM_IPV6_CHECK=1 ./mihomo -f mihomo-tailscale.yaml`.
> Healthy log line: `Meta([198.18.0.0/30],[fdfe:dcba:9876::1])`.

This document describes: an Xray server (Hysteria2/QUIC UDP) forwarding all traffic
to an upstream SOCKS5, and two Mihomo (Clash Meta) client configs in full TUN mode.

## Workspace files

| File | Purpose |
|---|---|
| `server/config.json` | Xray server configuration (password placeholder) |
| `server/xray.service` | systemd unit for Xray |
| `clients/mihomo-client.yaml` | Mihomo client - Hysteria2 outbound - OPTIMIZED for Iran |
| `clients/mihomo-tailscale.yaml` | Mihomo client - Tailscale outbound - same base, foreign via Tailscale exit-node |
| `clients/ruleset/` | Runtime rule-provider cache (downloaded, never committed) |
| `ts-sni-relay.py` | SNI relay (Python stdlib only) |
| `ts-relay-net.sh` | Firewall + reply-path routing, port 443 only |
| `ts-sni-relay.service` | Relay systemd unit |
| `install.sh` | Relay install: copy + net.sh + enable/start + self-test |
| `SETUP.md` | This doc |

## 1. Server (Xray-core)

### Key decision: QUIC transport

The old Xray `quic` transport was removed in modern Xray-core (see XTLS/Xray-core#3772, #3788).
The QUIC transport doc page is a stub.

**Chosen replacement:** **Hysteria2** inbound/transport (`protocol: hysteria`, `method: hysteria`) - QUIC/UDP-based.

### Server requirements implemented

- Listen: `::` UDP `8443` (Hysteria2 QUIC, dual-stack v4/v6)
- Credentials: password placeholder (set the real one on the server only)
- All traffic redirected to upstream SOCKS5: `100.74.8.111:7890`
- No DNS / no extra resolve on Xray side (`targetStrategy: "AsIs"`, no `dns` block, no sniffing)
- No logs (`access: none`, `error: none`, `loglevel: none`) - use `warning` + file during bring-up
- systemd service provided

### Server config (`server/config.json`)

Single inbound `in-hysteria2` -> single outbound `proxy-out` (socks).
No `routing` block: with one outbound it is the default route. Add explicit routing only if you add more outbounds.

### systemd service (`server/xray.service`)

See `server/xray.service` in this slice.

### Xray release used

- **Version:** `v26.11.9`
- **Direct download:** https://github.com/XTLS/Xray-core/releases/download/v26.11.9/Xray-linux-64.zip

### Server install (Linux amd64)

```bash
# 1) Install binary
sudo unzip -o Xray-linux-64.zip -d /usr/local/bin/ xray
sudo mkdir -p /usr/local/share/xray
sudo unzip -o Xray-linux-64.zip -d /usr/local/share/xray geoip.dat geosite.dat
sudo chmod +x /usr/local/bin/xray

# 2) Install config (from this repo's server/ dir) + set the real password on the server only
sudo mkdir -p /usr/local/etc/xray
sudo cp server/config.json /usr/local/etc/xray/config.json
sudo sed -i 's/CHANGEME_HY2_PASSWORD/<real-hy2-password>/' /usr/local/etc/xray/config.json

# 3) Generate self-signed TLS cert (required by QUIC/Hysteria2)
# NOTE: must include SAN, modern TLS ignores bare CN:
sudo openssl req -x509 -nodes -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
  -days 3650 -keyout /usr/local/etc/xray/key.pem -out /usr/local/etc/xray/cert.pem \
  -subj "/CN=xray.local" -addext "subjectAltName=DNS:xray.local"

# Optional: pin fingerprint in Mihomo client instead of skip-cert-verify:
# openssl x509 -noout -fingerprint -sha256 -inform pem -in /usr/local/etc/xray/cert.pem

# 4) Install and start service
sudo cp server/xray.service /etc/systemd/system/xray.service
sudo systemctl daemon-reload
sudo systemctl enable --now xray
sudo systemctl status xray --no-pager

# 5) Firewall
sudo ufw allow 8443/udp
```

## 2. Relay (ts-sni-relay, forwarder 194.76.154.73)

Some Iranian ISPs block the whole port-443 path to Tailscale infrastructure
(`controlplane.tailscale.com` in `192.200.0.0/24`, `derp*`) regardless of SNI.
DNS resolves fine but TCP never completes. The relay on a clean IP reads only
the ClientHello SNI, forwards `*.tailscale.com` to the real backend (resolved
live), and pipes bytes without TLS termination.

Install (on the server, as root) — from this slice root:

```bash
sudo ./install.sh
# self-test inside install.sh: local /key must return mkey
curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 \
  'https://controlplane.tailscale.com:443/key?v=130'   # must return mkey
```

Routing note: if the server default route points into a tunnel, replies to
inbound :443 use table 100 / mark `0x1` via the physical gateway
(`ts-relay-net.sh`, idempotent). Port 22 is NOT handled here.

Phone side: the engine talking to control-plane/DERP is tsnet inside Mihomo,
which uses the phone OS DNS — so the phone needs `/system/etc/hosts` entries
(root) pointing controlplane/login/derp1-3 at the forwarder IP. The `hosts:`
block in `mihomo-tailscale.yaml` only affects app DNS, kept in sync anyway.
After changing hosts, wipe stale tsnet state and log in fresh.
Editing `/system/etc/hosts` directly never works (read-only original); use a
systemless-hosts module that bind-mounts its own file over it — current pick
is [bindhosts](https://github.com/bindhosts/bindhosts) (APatch/KernelSU/Magisk,
WebUI for custom rules). Add ONLY the five forwarder lines as custom rules and
skip its adblock sources. If default sources get enabled by accident (tens of
thousands of blocked entries), recover with `su -c bindhosts --force-reset`
(or the manager action button), then re-add the custom rules and verify with
`tail /system/etc/hosts`.

## 3. Client (Mihomo) - OPTIMIZED for Iran

Both `clients/mihomo-client.yaml` (Hysteria2) and `clients/mihomo-tailscale.yaml`
(Tailscale) share the same base. Only `proxies / proxy-groups / dns ts:// policy /
TUN route-exclude` differ.

### Client requirements implemented

- Mihomo full TUN, redirect everything through proxy
- Remote server (Hy2): `193.151.143.210:8443`
- Hysteria2 proxy with password (Hy2 config) / Tailscale node with exit-node (Tailscale config)
- Bypass LAN/private
- Bypass Iran domains and IPs (geo)
- Block ads locally
- Iranian UDP DNS only (no DoH/DoT/DoQ - they do not work reliably from Iran)

### Iran DNS optimization (both configs)

- `ipv6: false` globally + `dns.ipv6: false` in Hy2 config - no AAAA leaks, no AAAA delay
  (Tailscale config enables both - exit-node carries v6 end-to-end)
- `enhanced-mode: fake-ip` + `respect-rules: true`:
  - PROXY/foreign domains -> instant fake-ip, domain sent to proxy for remote resolution. No local foreign DNS query = no leak + fastest.
  - DIRECT/Iranian domains -> real IP via `direct-nameserver` (Iranian UDP).
- `cache-algorithm: arc` + `profile.store-fake-ip: true` - adaptive cache + persist across restarts
- `use-system-hosts: false`, `use-hosts: true` - never fall back to system DNS (hijack/leak risk in Iran)
- `default-nameserver / proxy-server-nameserver / direct-nameserver / nameserver`:
  - `178.22.122.100`, `185.51.200.2` (Iranian UDP)
- `nameserver-policy: "rule-set:ir"` -> Iranian UDP
- `direct-nameserver-follow-policy: false` - explicit, no loop
- No `fallback:` block - in fake-ip mode foreign domains never hit `nameserver`, so no fallback leak path
- `tun.dns-hijack: [any:53, tcp://any:53]` - hijack all port-53, prevents app bypass / ISP hijack
- `tun.route-exclude-address`: DNS IPs (+ Hy2 server IP in Hy2 config) bypass TUN - anti-loop, direct UDP 53
- `sniffer.override-destination: true` for HTTP/TLS/QUIC - IP connections re-routed by sniffed domain, needed for `ircidr no-resolve` to work correctly
- `fake-ip-filter` (blacklist): `*.lan *.local *.arpa time.* ntp.*` (+ `*.ts.net *.tailscale.com` in Tailscale config) get real IP

### TUN (both configs)

- `stack: mixed`, `auto-route`, `auto-detect-interface`, `strict-route`, `mtu: 9000`, `udp-timeout: 300`
- `route-address: [0.0.0.0/1, 128.0.0.0/1]` - full IPv4 via TUN
  (Tailscale config adds `::/0` + `inet6-address` for full IPv6 via TUN)
- Hy2 config excludes `193.151.143.210/32` + DNS IPs from TUN (anti-loop)
- Tailscale config excludes DNS IPs + `192.200.0.0/24` + forwarder IP from TUN

### Rules (both configs)

```yaml
rules:
  - IP-CIDR,178.22.122.100/32,DIRECT,no-resolve
  - IP-CIDR,185.51.200.2/32,DIRECT,no-resolve
  - IP-CIDR,78.157.42.100/32,DIRECT,no-resolve
  - IP-CIDR,78.157.42.101/32,DIRECT,no-resolve
  - RULE-SET,private,DIRECT,no-resolve   # bypass LAN/private
  - RULE-SET,category-ads-all,REJECT     # block ads
  - RULE-SET,ir,DIRECT                   # bypass Iran domains/geo
  - RULE-SET,ircidr,DIRECT,no-resolve    # bypass Iran IPs if IP already available (no DNS lookup)
  - MATCH,PROXY                          # Hy2: via xray-hy2 / Tailscale: via tailscale exit-node
```

Rule providers from Chocolate4U/Iran-clash-rules:
`private` (ipcidr) -> DIRECT, `ir` (domain) -> DIRECT,
`ircidr` (ipcidr) -> DIRECT, `category-ads-all` (domain) -> REJECT.

### Config A - Hysteria2 (`clients/mihomo-client.yaml`)

Set the real password locally (never commit it):

```bash
mkdir -p ~/.config/mihomo
sed 's/CHANGEME_HY2_PASSWORD/<real-hy2-password>/' clients/mihomo-client.yaml > ~/.config/mihomo/config.yaml
sudo mihomo -d ~/.config/mihomo
```

- **Proxy:** `hysteria2` to `193.151.143.210:8443`, `sni: xray.local`, `skip-cert-verify: true`, `alpn: [h3]`
- For better security, replace `skip-cert-verify: true` with `fingerprint:` (see server install step).
- `PROXY` group: `xray-hy2, DIRECT`

### Config B - Tailscale (`clients/mihomo-tailscale.yaml`)

Same base, but outbound is native Tailscale (`tsnet`, no `tailscaled` needed).
Foreign traffic goes via Tailscale exit-node, Iranian traffic bypasses.

```bash
# 1) Put your auth key in a local copy (never in the repo)
sed 's/tskey-auth-xxxx/<real-auth-key>/' clients/mihomo-tailscale.yaml > ~/.config/mihomo/config.yaml
# 2) Run
mkdir -p ~/.config/mihomo
sudo mihomo -d ~/.config/mihomo
# 3) First connection to tailscale node may timeout while tsnet logs in - retry once.
```

- You MUST have an exit-node outside Iran in your tailnet, otherwise public internet via Tailscale fails by design (only `100.64.0.0/10` works).
- To pin: `exit-node: 100.x.y.z` or hostname instead of `auto:any`.
- For Headscale: uncomment `control-url: https://headscale.example.com`.
- If `controlplane.tailscale.com` is blocked, set `dialer-proxy:` to a working outbound name.
- Get auth key: https://login.tailscale.com/admin/settings/keys (reusable or ephemeral).
- First run without `auth-key` prints interactive login URL in logs.
- DNS extras vs Hy2 config:
  - `nameserver-policy: "+.ts.net / +.tailscale.com" -> ts://tailscale` (MagicDNS via Tailscale)
  - `fake-ip-filter += *.ts.net, *.tailscale.com` (must get real 100.x, never fake-ip)
- `state-dir: ./tailscale` stores tsnet state. Use an absolute path (e.g. `/var/lib/mihomo/tailscale`) on Linux; never commit it.

### Verify config

```bash
mkdir -p /tmp/mihomo-test
/usr/bin/mihomo -t -d /tmp/mihomo-test -f clients/mihomo-client.yaml
/usr/bin/mihomo -t -d /tmp/mihomo-test -f clients/mihomo-tailscale.yaml
```

Smoke-test checklist:

- [x] YAML parses, required top-level keys present
- [x] No DoH/DoT/DoQ in any `*-nameserver` (UDP-only for Iran)
- [x] `fake-ip + respect-rules + dns-hijack` present (no leak, fast)
- [x] `route-exclude` for DNS (+ Hy2 server) present (anti-loop)
- [x] Tailscale: `exit-node: auto:any`, `udp: true`, `accept-routes: true`, `ts://` policy + fake-ip bypass for `*.ts.net`
- [x] Rules order: private -> ads REJECT -> ir/ircidr DIRECT -> MATCH
- [x] No live secrets in repo (placeholders only)

## 4. Notes / caveats

- **QUIC/Hysteria2 TLS:** server requires cert/key. Self-signed must include SAN (`DNS:xray.local`). Client currently uses `skip-cert-verify: true`.
- **Upstream SOCKS5:** Xray forwards as-is to `100.74.8.111:7890`. End-to-end UDP and IPv6 support depend on that upstream.
- **No DNS/resolve on server:** intentional (`targetStrategy: "AsIs"`, no dns block).
- **Iran UDP-only:** DoH/DoT/DoQ are intentionally NOT used. All `*-nameserver` are bare UDP IPs.
- **`nameserver-policy` rule-set:** must be domain-compatible. `private` is ipcidr, so it cannot be used in `nameserver-policy` (only `ir` domain set is used there).
- **Firewall:** open UDP `8443` on server v4/v6. Tailscale config needs no inbound port.
- **Secrets:** placeholders in repo (`CHANGEME_HY2_PASSWORD`, `tskey-auth-xxxx`). Set real values only on target machines. Rotate if shared.

## 5. References

- Xray docs: https://xtls.github.io/en/config/
- Hysteria inbound: https://xtls.github.io/en/config/inbounds/hysteria.html
- Hysteria transport: https://xtls.github.io/en/config/transports/hysteria.html
- Xray transport/streamSettings: https://xtls.github.io/en/config/transport.html
- Xray socks outbound: https://xtls.github.io/en/config/outbounds/socks.html
- Xray log: https://xtls.github.io/en/config/log.html
- Xray Hysteria2 example: https://github.com/XTLS/Xray-examples/blob/main/Hysteria2/server.jsonc
- Mihomo docs: https://wiki.metacubex.one/en/config/
- Mihomo Hysteria2 proxy: https://wiki.metacubex.one/en/config/proxies/hysteria2/
- Mihomo Tailscale proxy: https://wiki.metacubex.one/en/config/proxies/tailscale/
- Mihomo TUN: https://wiki.metacubex.one/en/config/inbound/tun/
- Mihomo DNS: https://wiki.metacubex.one/en/config/dns/
- Mihomo rule-providers: https://wiki.metacubex.one/en/config/rule-providers/
- Iran clash rules: https://github.com/Chocolate4U/Iran-clash-rules
- Tailscale auth keys: https://tailscale.com/kb/1085/auth-keys
