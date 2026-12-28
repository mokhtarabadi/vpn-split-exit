#!/system/bin/sh
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
# Magisk/KernelSU/APatch late_start hook. Starts the rooted Mihomo client
# after boot. Full root is required for the TUN device.
set -eu
# pipefail is not POSIX; enable it only when the shell supports it.
if (set -o pipefail) 2>/dev/null; then set -o pipefail; fi

CLIENT_DIR="/data/adb/mihomo-client"
CONTROL="$CLIENT_DIR/control.sh"

# Wait until the framework is up so routing and DNS are usable.
i=0
while [ "$i" -lt 60 ]; do
  if [ -x /system/bin/getprop ]; then
    boot=""
    if boot="$(/system/bin/getprop sys.boot_completed)"; then
      :
    else
      boot=""
    fi
    if [ "$boot" = "1" ]; then
      break
    fi
  fi
  i=$((i + 1))
  sleep 2
done

if [ -r "$CONTROL" ]; then
  /system/bin/sh "$CONTROL" start
fi
