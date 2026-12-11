#!/usr/bin/env bash
# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
# Root bootstrap for the Proton-Google + WARP-rest split exit.
#
#   sudo bash install-root.sh [--name mywarp] [--authkey tskey-...]
#
# Steps (idempotent, safe to re-run):
#   1. Install the usque binary (staged at ~/vpn/staging by the unprivileged
#      prep; checksum already verified there).
#   2. Register personal WARP once (skipped if /etc/usque/config.json exists).
#   3. Install the usque-nativetun systemd unit + route hooks, enable + start.
#   4. Re-render the Proton split config (Google, v4+v6) and restart
#      wg-quick@proton so its specifics exist before the tunnel default.
#   5. Install Tailscale and advertise this host as an exit node (needs
#      --authkey once, or an interactive `tailscale up` afterwards; admin
#      console approval is a manual click).
#
# SSH safety: the on-connect hook pins the current gateway, the tunnel
# endpoints and all established SSH peers BEFORE flipping the default, so
# the session you run this from survives the cutover.
set -euo pipefail

NAME="split-warp"
TS_AUTHKEY="${TS_AUTHKEY:-}"
while [[ $# -gt 0 ]]; do
	case "$1" in
		--name) NAME="$2"; shift 2 ;;
		--authkey) TS_AUTHKEY="$2"; shift 2 ;;
		*) echo "usage: sudo bash $0 [--name NAME] [--authkey tskey-...]" >&2; exit 2 ;;
	esac
done

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAGING="$SRC_DIR/../staging"

[[ $EUID -eq 0 ]] || { echo "run as root (sudo bash $0)" >&2; exit 1; }

echo "--- [1/5] usque binary ---"
[[ -x $STAGING/usque ]] || { echo "missing $STAGING/usque" >&2; exit 1; }
install -m 755 "$STAGING/usque" /usr/local/bin/usque
usque version

echo "--- [2/5] WARP registration (personal) ---"
install -d -m 700 /etc/usque
install -m 755 "$SRC_DIR/usque-up.sh" /etc/usque/usque-up.sh
install -m 755 "$SRC_DIR/usque-down.sh" /etc/usque/usque-down.sh
install -m 755 "$SRC_DIR/ssh-link.sh" /etc/usque/ssh-link.sh
if [[ -f /etc/usque/config.json ]]; then
	echo "config exists, skipping register"
else
	usque --config /etc/usque/config.json register -a -n "$NAME"
	chmod 600 /etc/usque/config.json
fi

echo "--- [3/5] usque-nativetun service ---"
install -m 644 "$SRC_DIR/usque-nativetun.service" /etc/systemd/system/usque-nativetun.service
install -m 644 "$SRC_DIR/usque-ssh-link.service" /etc/systemd/system/usque-ssh-link.service
systemctl daemon-reload
systemctl enable --now usque-nativetun.service
systemctl enable usque-ssh-link.service
systemctl restart usque-ssh-link.service
sleep 8
systemctl is-active usque-nativetun.service

echo "--- [4/5] proton split (Google, v4+v6) ---"
bash "$SRC_DIR/../proton/render-config.sh"
if systemctl is-active --quiet wg-quick@proton.service; then
	systemctl restart wg-quick@proton.service
else
	systemctl enable --now wg-quick@proton.service
fi
sleep 3
wg show proton | sed -n '1,8p'

echo "--- [5/5] tailscale exit node ---"
if ! command -v tailscale >/dev/null 2>&1; then
	curl -fsSL https://tailscale.com/install.sh | sh
fi
echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/99-tailscale.conf
echo 'net.ipv6.conf.all.forwarding = 1' >> /etc/sysctl.d/99-tailscale.conf
sysctl -p /etc/sysctl.d/99-tailscale.conf
if [[ -n $TS_AUTHKEY ]]; then
	tailscale up --advertise-exit-node --authkey="$TS_AUTHKEY"
else
	echo "NO authkey given: run this yourself afterwards:"
	echo "  sudo tailscale up --advertise-exit-node"
	echo "then approve the exit node in the admin console (Machines > ... > Edit route settings)."
fi
tailscale status | head -8 || true

echo
echo "--- routes (expect: google->proton, default->tun) ---"
ip route show default
ip -6 route show default | head -2
ip route get 142.250.190.78 | head -1
echo "--- verify with: sudo bash $SRC_DIR/probe-split.sh ---"
