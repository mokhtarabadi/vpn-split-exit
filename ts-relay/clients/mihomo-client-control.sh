#!/bin/sh
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
# Start/stop/status helper for the Tailscale Mihomo client.
# Installed control.sh and home shortcuts export platform paths, then exec this helper.

set -eu
# pipefail is not POSIX; enable it only when the shell supports it.
if (set -o pipefail) 2>/dev/null; then set -o pipefail; fi

ACTION="${1:-status}"
case "$ACTION" in
  start|stop|restart|status) ;;
  *)
    echo "Usage: $0 {start|stop|restart|status}" >&2
    exit 2
    ;;
esac
PLATFORM="${CLIENT_PLATFORM:-linux}"
CLIENT_DIR="${CLIENT_DIR:-/etc/mihomo-client}"
MIHOMO_BIN="${MIHOMO_BIN:-/usr/local/bin/mihomo}"
CONFIG_DST="${CONFIG_DST:-$CLIENT_DIR/config.yaml}"
PIDFILE="${PIDFILE:-$CLIENT_DIR/mihomo-tailscale.pid}"
LOGFILE="${LOGFILE:-$CLIENT_DIR/mihomo-tailscale.log}"

is_running() {
  if [ -f "$PIDFILE" ]; then
    pid="$(cat "$PIDFILE")"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      return 0
    fi
  fi
  return 1
}

android_start() {
  if is_running; then
    echo "mihomo-tailscale already running"
    return 0
  fi
  if [ ! -x "$MIHOMO_BIN" ]; then
    echo "ERROR: $MIHOMO_BIN not found" >&2
    return 1
  fi
  "$MIHOMO_BIN" -t -d "$CLIENT_DIR" -f "$CONFIG_DST" >/dev/null
  SKIP_SYSTEM_IPV6_CHECK=1 "$MIHOMO_BIN" -d "$CLIENT_DIR" -f "$CONFIG_DST" </dev/null >>"$LOGFILE" 2>&1 &
  echo $! > "$PIDFILE"
  echo "Started mihomo-tailscale"
}

android_stop() {
  if ! is_running; then
    echo "mihomo-tailscale is not running"
    rm -f "$PIDFILE"
    return 0
  fi
  pid="$(cat "$PIDFILE")"
  kill "$pid" || true
  i=0
  while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 10 ]; do
    i=$((i + 1))
    sleep 1
  done
  if kill -0 "$pid" 2>/dev/null; then
    kill -9 "$pid" || true
  fi
  rm -f "$PIDFILE"
  echo "Stopped mihomo-tailscale"
}

android_status() {
  if is_running; then
    echo "mihomo-tailscale is running (pid $(cat "$PIDFILE"))"
    return 0
  fi
  echo "mihomo-tailscale is not running"
  return 1
}

linux_systemd() {
  if command -v systemctl >/dev/null 2>&1; then
    systemctl "$ACTION" mihomo-tailscale.service
    return $?
  fi
  echo "ERROR: systemctl not found" >&2
  return 1
}

linux_sysv() {
  if command -v service >/dev/null 2>&1; then
    service mihomo-tailscale "$ACTION"
    return $?
  fi
  if [ -x /etc/init.d/mihomo-tailscale ]; then
    /etc/init.d/mihomo-tailscale "$ACTION"
    return $?
  fi
  echo "ERROR: neither service nor /etc/init.d/mihomo-tailscale is available" >&2
  return 1
}

case "$PLATFORM" in
  android)
    case "$ACTION" in
      start) android_start ;;
      stop) android_stop ;;
      restart)
        android_stop
        android_start
        ;;
      status) android_status ;;
    esac
    ;;
  sysv) linux_sysv ;;
  systemd|linux) linux_systemd ;;
  *)
    echo "ERROR: unknown CLIENT_PLATFORM=$PLATFORM" >&2
    exit 1
    ;;
esac
