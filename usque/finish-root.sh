#!/usr/bin/env bash
# Sibling Docs: usque/README.md | Decisions: usque/DECISIONS.md
# Stage 2 (root): finish what the dpkg lock blocked + diagnose the hook.
#   sudo bash finish-root.sh   (TS_AUTHKEY env optional)
# Idempotent; safe to re-run.
set -uo pipefail

echo "--- [A] usque service log (hook diagnostics) ---"
journalctl -u usque-nativetun.service --no-pager -n 40 2>&1 | grep -vE '^\s*$' | tail -40
echo "--- stored gateway: $(cat /run/usque-gw 2>/dev/null || echo MISSING-hook-never-ran) ---"

echo "--- [B] tailscale install (waits out unattended-upgrades) ---"
for i in $(seq 1 30); do
	fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1 || break
	echo "dpkg locked, waiting ($i/30)..."
	sleep 10
done
if ! command -v tailscale >/dev/null 2>&1; then
	apt-get install -y tailscale || echo "APT-FAILED (will retry next run)"
fi

echo "--- [C] forwarding + tailscale up ---"
echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/99-tailscale.conf
echo 'net.ipv6.conf.all.forwarding = 1' >> /etc/sysctl.d/99-tailscale.conf
sysctl -p /etc/sysctl.d/99-tailscale.conf
if command -v tailscale >/dev/null 2>&1; then
	if tailscale status >/dev/null 2>&1; then
		tailscale set --advertise-exit-node
		tailscale status | head -8
	elif [[ -n ${TS_AUTHKEY:-} ]]; then
		tailscale up --advertise-exit-node --authkey="$TS_AUTHKEY"
		tailscale status | head -8
	else
		echo "ACTION-NEEDED: run 'sudo tailscale up --advertise-exit-node' interactively, then approve in admin console."
	fi
fi

echo "--- [D] default-route state ---"
ip route show default
if ! ip route show default | grep -q "dev tun"; then
	echo "refreshing hooks+unit from repo, restarting usque-nativetun..."
	SDIR="$(dirname "${BASH_SOURCE[0]}")"
	install -m 755 "$SDIR/usque-up.sh" /etc/usque/usque-up.sh
	install -m 755 "$SDIR/usque-down.sh" /etc/usque/usque-down.sh
	install -m 644 "$SDIR/usque-nativetun.service" /etc/systemd/system/usque-nativetun.service
	systemctl daemon-reload
	systemctl restart usque-nativetun.service
	sleep 10
	journalctl -u usque-nativetun.service --no-pager -n 15 2>&1 | tail -15
	ip route show default
	ip -6 route show default | head -2
fi

echo "--- [E] probe ---"
bash "$(dirname "${BASH_SOURCE[0]}")/probe-split.sh" || true

echo "--- [F] cloudflared + tailnet ---"
systemctl is-active cloudflared.service || echo "cloudflared NOT active"
ss -tn state established 2>/dev/null | grep -qE ':(443|7844)\s' && echo "cloudflared edge connection present" || echo "no edge connection visible (check: sudo journalctl -u cloudflared -n 20)"
tailscale status 2>/dev/null | head -4 || echo "tailscale status unavailable"
