#!/usr/bin/env bash
# Sibling Docs: proton/README.md | Decisions: proton/DECISIONS.md
# Render the Proton WireGuard config into a Google-only split tunnel.
#
#   src  : Proton download, full tunnel (AllowedIPs 0.0.0.0/0)
#   dest : /etc/wireguard/proton.conf, Google CIDRs only
#
# Usage:
#   sudo bash render-config.sh [src] [dest]
#   DRY_RUN=1 bash render-config.sh [src]      # print result, private key masked
#
# Google-only split: 16 Google IPv4 + 14 Google IPv6 ranges go through the
# tunnel; everything else, including the SSH session and cloudflared,
# keeps using the host default route (which the usque hook points at WARP).
# The DNS line is dropped because this host has no systemd-resolved or
# NetworkManager, so wg-quick must not rewrite /etc/resolv.conf.
# (Spotify was tried here and removed: no official feed, live traffic is
# Fastly/Akamai/GCP and mostly missed the legacy list. See ../usque/README.)
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${1:-$DIR/proton.conf}"
DEST="${2:-/etc/wireguard/proton.conf}"
DRY_RUN="${DRY_RUN:-0}"

# Google-owned IPv4 ranges (Search, Gstatic, Google APIs, Cloud frontends).
GOOGLE_CIDRS=(
	142.250.0.0/15
	172.217.0.0/16
	216.58.192.0/19
	216.239.32.0/19
	74.125.0.0/16
	209.85.128.0/17
	108.177.0.0/17
	173.194.0.0/16
	64.233.160.0/19
	66.102.0.0/20
	66.249.64.0/19
	72.14.192.0/18
	207.126.144.0/20
	35.190.0.0/17
	35.191.0.0/16
	34.128.0.0/10
)

# Google IPv6 ranges (subset of https://www.gstatic.com/ipranges/goog.json,
# refreshed 2026-12-09; covers Search/frontends/GCP the same way as above).
GOOGLE_IPV6=(
	2001:4860::/32
	2404:6800::/32
	2404:f340::/32
	2600:1900::/29
	2605:ef80::/32
	2606:40::/32
	2606:73c0::/32
	2607:f8b0::/32
	2620:11a:a000::/40
	2620:120:e000::/40
	2800:3f0::/32
	2a00:1450::/32
	2a03:ace0::/32
	2c0f:fb50::/32
)

die() {
	printf 'error: %s\n' "$*" >&2
	exit 1
}

[[ -f $SRC ]] || die "no config at $SRC — download one from account.protonvpn.com"
grep -q '^\[Interface\]' "$SRC" || die "$SRC has no [Interface] section"
grep -q '^\[Peer\]' "$SRC" || die "$SRC has no [Peer] section"

ALLOWED_ALL=$(
	{
		printf '%s\n' "${GOOGLE_CIDRS[@]}"
		printf '%s\n' "${GOOGLE_IPV6[@]}"
	} | paste -sd ',' - | sed 's/,/, /g'
)

rewrite() {
	awk -v allowed="$ALLOWED_ALL" '
    BEGIN { peer = 0 }
    /^\[Interface\]/ { print; next }
    /^\[Peer\]/      { print; peer = 1; next }
    /^[[:space:]]*DNS[[:space:]]*=/ { next }
    /^[[:space:]]*AllowedIPs[[:space:]]*=/ {
      if (peer) { print "AllowedIPs = " allowed; next }
    }
    { print }
  ' "$SRC"
}

if [[ $DRY_RUN == 1 ]]; then
	rewrite | sed -E 's/^(PrivateKey[[:space:]]*=[[:space:]]*).*/\1<redacted>/'
	exit 0
fi

[[ $EUID -eq 0 ]] || die "run as root (sudo bash $0)"

install -d -m 700 "$(dirname "$DEST")"
umask 077
rewrite >"$DEST"
chmod 600 "$DEST"

grep -q '^AllowedIPs = 142\.250' "$DEST" || die "rewrite failed: AllowedIPs not narrowed"
grep -q '2001:4860::/32' "$DEST" || die "rewrite failed: Google IPv6 missing"
grep -q '^\[Peer\]' "$DEST" || die "rewrite failed: [Peer] lost"
grep -q '^DNS' "$DEST" && die "rewrite failed: DNS still present"
grep -q '^Address = .*:.*' "$DEST" || die "rewrite failed: IPv6 inner address lost (Address must keep both families)"

printf 'rendered %s (%d google-v4 + %d google-v6 cidrs, split tunnel)\n' "$DEST" "${#GOOGLE_CIDRS[@]}" "${#GOOGLE_IPV6[@]}"
