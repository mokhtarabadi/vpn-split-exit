# Tailscale SNI Relay + Mihomo Client Setup (Iran-Optimized)

> Layout in this repo: relay lives at `ts-relay/` root (`ts-sni-relay.py`, `ts-sni-relay.service`, `install.sh`), phone config in `ts-relay/clients/mihomo-tailscale.yaml`.
>
> Secrets stay placeholders in this repo: Tailscale `auth-key` is `tskey-auth-xxxx`. Put real values only on the client device, never in chat or commits.
>
> Forwarder clean IP: `194.76.154.73` (public, safe). `tsnet` inside Mihomo uses the phone's OS resolver (`/system/etc/hosts`), not the `hosts:` block in `mihomo-tailscale.yaml` — update BOTH the phone hosts file and the `hosts:` block if the forwarder IP ever changes.
>
> IPv6: enabled in `mihomo-tailscale.yaml` (`ipv6: true`, `dns.ipv6: true`, `fake-ip-range6`, TUN `inet6-address` + `::/0` route) because the Tailscale exit node carries v4+v6 end-to-end. On v4-only LANs/carriers, Mihomo disables the TUN v6 address at startup (`Meta([198.18.0.0/30],[])`) unless forced on:
> `sudo SKIP_SYSTEM_IPV6_CHECK=1 ./mihomo -f mihomo-tailscale.yaml`
> On Android, the Mihomo app's own IPv6 toggle (default off) must also be enabled; the YAML cannot override the VpnService interface settings.
> Healthy log line: `Meta([198.18.0.0/30],[fdfe:dcba:9876::1])`.

## Workspace Files

| File | Purpose |
|---|---|
| `ts-sni-relay.py` | Dual-stack TLS SNI relay for `*.tailscale.com` (Python stdlib only) |
| `ts-sni-relay.service` | Hardened systemd unit (`User=ts-relay`, `CAP_NET_BIND_SERVICE`) |
| `install.sh` | Root install: creates `ts-relay` user, installs unit + script, allows `443/tcp`, runs self-tests |
| `clients/mihomo-tailscale.yaml` | Mihomo client config (foreign traffic via Tailscale exit-node, Iran direct) |
| `clients/ruleset/` | Runtime rule-provider cache (downloaded, never committed) |
| `SETUP.md` | This guide |

## 1. Server Relay (`ts-sni-relay`, forwarder `194.76.154.73`)

Some Iranian ISPs block port 443 to Tailscale infrastructure (`controlplane.tailscale.com`, `derp*`) regardless of SNI. The relay on a clean VPS IP inspects only the TLS ClientHello SNI, validates `*.tailscale.com` against a strict RFC subdomain pattern, resolves the real backend via live DNS, and pipes TCP bytes without TLS termination.

Install on the server (as root, from repo root):

```bash
sudo bash ts-relay/install.sh
```

Reply-path routing for `:443` is owned by Mihomo (`SRC-PORT,443,via-physical` after `100.64.0.0/10,via-tailscale`), so Tailscale-peer replies stay on `tailscale0` while public `:443` replies exit `ens3` (ADR-003).

Manual self-test:

```bash
curl -m 10 -s --resolve controlplane.tailscale.com:443:127.0.0.1 \
  'https://controlplane.tailscale.com:443/key?v=130'   # must return mkey
curl -m 5 -sk --resolve example.com:443:127.0.0.1 \
  'https://example.com:443/'                           # must fail (disallowed SNI)
```

## 2. Phone Hosts (`bindhosts`)

Because `tsnet` inside Mihomo uses the phone's OS DNS (`/system/etc/hosts`), point `controlplane.tailscale.com`, `login.tailscale.com`, and `derp1.tailscale.com`..`derp3.tailscale.com` at the forwarder IP (`194.76.154.73`).

- Use [bindhosts](https://github.com/bindhosts/bindhosts) (APatch/KernelSU/Magisk) with custom rules only and skip its adblock sources.
- If default adblock sources are enabled by accident, recover with `su -c bindhosts --force-reset`, re-add the five forwarder lines, and verify with `tail /system/etc/hosts`.
- After changing hosts, wipe stale `tsnet` state and log in fresh.

## 3. Client (`clients/mihomo-tailscale.yaml`)

- **TUN + IPv6:** `stack: mixed`, `auto-route: true`, `strict-route: true`, `mtu: 9000`, `route-address: [0.0.0.0/1, 128.0.0.0/1, ::/0]`.
- **Exclusions (`route-exclude-address`):** Shecan bootstrap IPs (`178.22.122.100/32`, `185.51.200.2/32`), `192.200.0.0/24` (Tailscale control-plane), and `194.76.154.73/32` (SNI forwarder).
- **Iran DNS optimization:** `tun.dns-hijack: [any:53, tcp://any:53]` stays enabled as a local anti-leak trap blocking plaintext port-53 leaks to Iranian ISPs; `default-nameserver` keeps IP-only Shecan bootstrap (`178.22.122.100`, `185.51.200.2`, protected by TLS certificate verification on `free.shecan.ir`); `proxy-server-nameserver`, `direct-nameserver`, `rule-set:ir`, and `+.tailscale.com` use encrypted `https://free.shecan.ir/dns-query#direct` (no plaintext UDP/53, no cold-boot deadlock under `respect-rules: true`); `prefer-h3` stays `false`; foreign `nameserver` uses Cloudflare DoH v4+v6 `#tailscale`; `+.ts.net` uses `ts://tailscale`; `rule-set:ir` stays in `fake-ip-filter` for real A/AAAA.
- **Direct outbound:** built-in `DIRECT` cannot be overridden (`proxy DIRECT is the duplicate name`). The client uses `direct` (`type: direct`, `ip-version: dual`) for Iranian and bootstrap traffic.
- **Rules:** Iranian DNS direct -> `private` direct -> `category-ads-all` reject (`Chocolate4U/Iran-clash-rules`, Persian plus global ads, placed ahead of Iranian direct rules so Iranian ads do not bypass into `direct`; keeps `bindhosts` custom-rules-only) -> `ir` / `ircidr` direct -> `MATCH,PROXY` (`tailscale` exit-node).

## 4. Client as a systemd service (Linux, optional)

For a Linux client that should run `clients/mihomo-tailscale.yaml` continuously. Do **not** run this on the exit-node host: the unit declares `Conflicts=mihomo.service`, and two full-tunnel TUNs cannot share a host.

```bash
sudo bash ts-relay/clients/install-client-service.sh
# first run installs /etc/mihomo-client/config.yaml and stops at the placeholder
sudoedit /etc/mihomo-client/config.yaml   # replace tskey-auth-xxxx and set exit-node
sudo bash ts-relay/clients/install-client-service.sh
sudo systemctl enable --now mihomo-tailscale.service
```

- The unit sets `SKIP_SYSTEM_IPV6_CHECK=1`, so the TUN v6 address and `fake-ip-range6` survive on v4-only hosts.
- The installer never overwrites an existing `/etc/mihomo-client/config.yaml` (it holds the auth key and tsnet state).
- Validate-only unless you pass `ENABLE_MIHOMO_CLIENT=1`.
- Rollback: `sudo systemctl disable --now mihomo-tailscale.service`.
