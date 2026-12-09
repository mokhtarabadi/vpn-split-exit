#!/usr/bin/env bash
# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
# Bring up the Proton VPN WireGuard tunnel as a Google-only split tunnel.
#
#   sudo bash up.sh [/path/to/proton.conf]
#
# For boot persistence use the systemd path instead (install-service.sh):
# this script is the manual switch, the unit is the automatic one.
#
# Why a split tunnel: this host is reached over plain SSH (no Tailscale, no
# console fallback). A Proton full-tunnel config carries AllowedIPs 0.0.0.0/0
# and replaces the default route, which kills the SSH session the moment the
# tunnel comes up. render-config.sh narrows AllowedIPs to Google, so ens3 stays
# the default route and only Google-bound traffic goes through Proton.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF_SRC="${1:-$DIR/proton.conf}"
IFACE=proton

die() {
	printf 'error: %s\n' "$*" >&2
	exit 1
}

[[ $EUID -eq 0 ]] || die "run as root (sudo bash $0)"
command -v wg-quick >/dev/null 2>&1 || die "wireguard-tools missing: sudo apt install -y wireguard-tools"

bash "$DIR/render-config.sh" "$CONF_SRC"

# Idempotent restart: drop a leftover interface from an earlier manual run.
if wg show "$IFACE" >/dev/null 2>&1; then
	printf 'tunnel %s already up, restarting\n' "$IFACE"
	wg-quick down "$IFACE" >/dev/null 2>&1 || true
fi

wg-quick up "$IFACE"
sleep 3

printf '\n--- tunnel ---\n'
wg show "$IFACE" | sed -n '1,14p'

printf '\n--- routing ---\n'
for ip in 8.8.8.8 142.250.190.78; do
	printf '%-16s %s\n' "$ip" "$(ip route get "$ip" 2>/dev/null | head -1)"
done
printf '%-16s %s\n' "default" "$(ip route show default | head -1)"

printf '\n--- resolved google ips and their route ---\n'
for host in generativelanguage.googleapis.com cloudcode-pa.googleapis.com www.googleapis.com oauth2.googleapis.com accounts.google.com; do
	for ip in $(getent ahostsv4 "$host" 2>/dev/null | awk '{print $1}' | sort -u); do
		dev=$(ip route get "$ip" 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
		mark="OK"
		[[ $dev == "$IFACE" ]] || mark="WARN not-tunneled"
		printf '%-38s %-16s %-6s %s\n' "$host" "$ip" "${dev:-none}" "$mark"
	done
done

printf '\n--- reachability ---\n'
for host in generativelanguage.googleapis.com cloudcode-pa.googleapis.com www.google.com; do
	printf '%-38s %s\n' "$host" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 12 "https://$host" || echo fail)"
done
