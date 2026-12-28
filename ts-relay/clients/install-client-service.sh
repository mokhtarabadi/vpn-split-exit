#!/usr/bin/env bash
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
# One-shot installer for the Tailscale Mihomo client.
# Supports systemd Linux, MX Linux sysVinit (`service`), and rooted Android.
# NOT for the exit-node host (the client TUN conflicts with mihomo.service)
# and NOT for unrooted phones (the stock Android app owns VpnService).
# Reads a gitignored key.txt and autofills auth-key. Never prints the key.
# Validate-only by default; ENABLE_MIHOMO_CLIENT=1 also enables/starts.
# Must run as root: sudo bash ts-relay/clients/install-client-service.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLIENT_ROOT="${CLIENT_ROOT:-}"
KEY_FILE="${KEY_FILE:-$SCRIPT_DIR/key.txt}"
PLACEHOLDER="tskey-auth-xxxx"
SKIP_ROOT_CHECK="${SKIP_ROOT_CHECK:-0}"
ENABLE_MIHOMO_CLIENT="${ENABLE_MIHOMO_CLIENT:-0}"

if [ "$SKIP_ROOT_CHECK" != "1" ]; then
  [ "$(id -u)" -eq 0 ] || { echo "ERROR: must run as root" >&2; exit 1; }
fi

# Prefix helper so smoke tests can install into a temp root.
prefix_path() {
  local path="$1"
  if [ -n "$CLIENT_ROOT" ]; then
    printf '%s%s\n' "$CLIENT_ROOT" "$path"
  else
    printf '%s\n' "$path"
  fi
}

detect_platform() {
  if [ -n "${INIT_SYSTEM:-}" ] && [ "${INIT_SYSTEM}" != "auto" ]; then
    printf '%s\n' "$INIT_SYSTEM"
    return 0
  fi
  if [ -f /system/build.prop ] || [ -d /data/adb ] || command -v getprop >/dev/null 2>&1; then
    printf '%s\n' "android"
    return 0
  fi
  if [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then
    printf '%s\n' "systemd"
    return 0
  fi
  if command -v service >/dev/null 2>&1 || [ -d /etc/init.d ]; then
    printf '%s\n' "sysv"
    return 0
  fi
  echo "ERROR: cannot detect systemd, sysVinit/service, or rooted Android" >&2
  return 1
}

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

# POSIX single-quote a value so baked wrapper paths survive spaces.
sh_quote() {
  local sq="'\''"
  printf "'%s'" "${1//\'/$sq}"
}

read_key_file() {
  local file="$1"
  local line key=""
  [ -f "$file" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="$(trim "$line")"
    [ -n "$line" ] || continue
    key="$line"
    break
  done < "$file"
  [ -n "$key" ] || return 1
  printf '%s' "$key"
}

config_auth_key() {
  local file="$1"
  local line prefix key=""
  [ -f "$file" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      *auth-key:*)
        prefix="${line%%auth-key:*}"
        [ -z "$(trim "$prefix")" ] || continue
        key="${line#*auth-key:}"
        key="${key%%#*}"
        key="$(trim "$key")"
        printf '%s' "$key"
        return 0
        ;;
    esac
  done < "$file"
  return 1
}

write_config_with_key() {
  local src="$1"
  local dst="$2"
  local key="$3"
  local tmp line prefix replaced=0
  tmp="$(mktemp "${dst}.XXXXXX")"
  # Replace only an uncommented auth-key field, preserving its indentation.
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      *auth-key:*)
        prefix="${line%%auth-key:*}"
        if [ -z "$(trim "$prefix")" ]; then
          printf '%sauth-key: %s\n' "$prefix" "$key" >> "$tmp"
          replaced=1
          continue
        fi
        ;;
    esac
    printf '%s\n' "$line" >> "$tmp"
  done < "$src"
  if [ "$replaced" -ne 1 ]; then
    rm -f "$tmp"
    echo "ERROR: no active auth-key field found in $src" >&2
    return 1
  fi
  chmod 0600 "$tmp"
  mv -f "$tmp" "$dst"
}

validate_key() {
  local key="$1"
  case "$key" in
    "$PLACEHOLDER"|"")
      return 1
      ;;
    tskey-auth-*)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

PLATFORM="$(detect_platform)"
case "$PLATFORM" in
  systemd|sysv|android) ;;
  *)
    echo "ERROR: INIT_SYSTEM must be systemd, sysv, android, or auto (got '$PLATFORM')" >&2
    exit 1
    ;;
esac

if [ "$PLATFORM" = "android" ]; then
  CLIENT_DIR="$(prefix_path /data/adb/mihomo-client)"
  MIHOMO_BIN="${MIHOMO_BIN:-$CLIENT_DIR/mihomo}"
  if [ ! -x "$MIHOMO_BIN" ] && [ -x /usr/local/bin/mihomo ]; then
    MIHOMO_BIN="/usr/local/bin/mihomo"
  fi
else
  CLIENT_DIR="$(prefix_path /etc/mihomo-client)"
  MIHOMO_BIN="${MIHOMO_BIN:-/usr/local/bin/mihomo}"
fi

CONFIG_SRC="$SCRIPT_DIR/mihomo-tailscale.yaml"
CONFIG_DST="$CLIENT_DIR/config.yaml"

[ -x "$MIHOMO_BIN" ] || {
  echo "ERROR: $MIHOMO_BIN not found. Install Mihomo first or set MIHOMO_BIN." >&2
  exit 1
}

install -d -m 0750 "$CLIENT_DIR" "$CLIENT_DIR/ruleset"

AUTH_KEY=""
if AUTH_KEY="$(read_key_file "$KEY_FILE")"; then
  if ! validate_key "$AUTH_KEY"; then
    echo "ERROR: $KEY_FILE does not contain a usable tskey-auth key" >&2
    exit 1
  fi
else
  AUTH_KEY=""
fi

EXISTING_KEY=""
if [ -f "$CONFIG_DST" ]; then
  EXISTING_KEY="$(config_auth_key "$CONFIG_DST" || true)"
fi

if [ -n "$EXISTING_KEY" ] && [ "$EXISTING_KEY" != "$PLACEHOLDER" ]; then
  echo "Keeping existing config: $CONFIG_DST"
elif [ -n "$AUTH_KEY" ]; then
  write_config_with_key "$CONFIG_SRC" "$CONFIG_DST" "$AUTH_KEY"
  echo "Installed config with auth-key from key file (value hidden): $CONFIG_DST"
else
  if [ ! -f "$CONFIG_DST" ]; then
    install -m 0600 "$CONFIG_SRC" "$CONFIG_DST"
  fi
  echo "ERROR: auth-key is still the placeholder in $CONFIG_DST" >&2
  echo "Create gitignored $SCRIPT_DIR/key.txt with the Tailscale auth key, then re-run." >&2
  exit 1
fi

FINAL_KEY="$(config_auth_key "$CONFIG_DST" || true)"
if ! validate_key "$FINAL_KEY"; then
  echo "ERROR: installed config still lacks a usable auth-key" >&2
  exit 1
fi

"$MIHOMO_BIN" -t -d "$CLIENT_DIR" -f "$CONFIG_DST" >/dev/null 2>&1 \
  && echo "Config test: OK" \
  || { echo "ERROR: config failed mihomo -t; aborting install." >&2; exit 1; }

write_control_wrapper() {
  local dest="$1"
  local platform="$2"
  local client_dir="$3"
  local mihomo_bin="$4"
  local allow_noexec="${5:-0}"
  local helper="$client_dir/mihomo-client-control.sh"
  local dest_dir shebang
  dest_dir="$(dirname "$dest")"
  # Create the parent only when missing. Never chmod an existing CLIENT_DIR
  # or SHORTCUT_HOME, which would widen private directory modes.
  if [ ! -d "$dest_dir" ]; then
    install -d -m 0755 "$dest_dir"
  fi
  if [ "$platform" = "android" ]; then
    shebang='#!/system/bin/sh'
  else
    shebang='#!/bin/sh'
  fi
  {
    printf '%s\n' "$shebang"
    printf '%s\n' '# Generated by ts-relay/clients/install-client-service.sh'
    printf '%s\n' 'set -eu'
    printf 'CLIENT_PLATFORM=%s\n' "$(sh_quote "$platform")"
    printf 'CLIENT_DIR=%s\n' "$(sh_quote "$client_dir")"
    printf 'MIHOMO_BIN=%s\n' "$(sh_quote "$mihomo_bin")"
    printf 'CONFIG_DST=%s\n' "$(sh_quote "$client_dir/config.yaml")"
    printf 'PIDFILE=%s\n' "$(sh_quote "$client_dir/mihomo-tailscale.pid")"
    printf 'LOGFILE=%s\n' "$(sh_quote "$client_dir/mihomo-tailscale.log")"
    printf 'export CLIENT_PLATFORM CLIENT_DIR MIHOMO_BIN CONFIG_DST PIDFILE LOGFILE\n'
    if [ "$platform" = "android" ]; then
      printf 'if [ -x /system/bin/sh ]; then exec /system/bin/sh %s "$@"; fi\n' "$(sh_quote "$helper")"
      printf 'exec /bin/sh %s "$@"\n' "$(sh_quote "$helper")"
    else
      printf 'exec /bin/sh %s "$@"\n' "$(sh_quote "$helper")"
    fi
  } > "$dest"
  if [ "$allow_noexec" = "1" ]; then
    chmod 0755 "$dest" || echo "WARN: could not chmod $dest (noexec storage); run with sh $dest" >&2
  else
    chmod 0755 "$dest"
  fi
}

install_control() {
  local dest="$1"
  local platform="$2"
  local client_dir="$3"
  local mihomo_bin="$4"
  local allow_noexec="${5:-0}"
  local helper="$client_dir/mihomo-client-control.sh"
  local wrapper="$client_dir/control.sh"
  install -d -m 0750 "$client_dir"
  install -m 0755 "$SCRIPT_DIR/mihomo-client-control.sh" "$helper"
  # Bake platform paths into control.sh so boot hooks and su commands work
  # without extra environment variables.
  write_control_wrapper "$wrapper" "$platform" "$client_dir" "$mihomo_bin"
  if [ "$dest" != "$wrapper" ]; then
    write_control_wrapper "$dest" "$platform" "$client_dir" "$mihomo_bin" "$allow_noexec"
  fi
}

SHORTCUT_HOME="${SHORTCUT_HOME:-}"
if [ -z "$SHORTCUT_HOME" ]; then
  if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
    SHORTCUT_HOME="$(getent passwd "$SUDO_USER" | cut -d: -f6 || true)"
  elif [ -n "${HOME:-}" ] && [ "$HOME" != "/root" ]; then
    SHORTCUT_HOME="$HOME"
  fi
fi

case "$PLATFORM" in
  systemd)
    UNIT_DST="$(prefix_path /etc/systemd/system/mihomo-tailscale.service)"
    install -d -m 0755 "$(dirname "$UNIT_DST")"
    install -m 0644 "$SCRIPT_DIR/mihomo-tailscale.service" "$UNIT_DST"
    if [ -z "$CLIENT_ROOT" ]; then
      systemctl daemon-reload
    fi
    echo "Unit installed: $UNIT_DST"
    install_control "$CLIENT_DIR/control.sh" systemd "$CLIENT_DIR" "$MIHOMO_BIN"
    if [ -n "$SHORTCUT_HOME" ]; then
      if [ ! -d "$SHORTCUT_HOME" ]; then
        install -d -m 0755 "$SHORTCUT_HOME"
      fi
      install_control "$SHORTCUT_HOME/mihomo-tailscale-client.sh" systemd "$CLIENT_DIR" "$MIHOMO_BIN"
      echo "Home shortcut: $SHORTCUT_HOME/mihomo-tailscale-client.sh"
    fi
    if [ -z "$CLIENT_ROOT" ] && systemctl is-active --quiet mihomo-tailscale.service; then
      systemctl restart mihomo-tailscale.service
      echo "mihomo-tailscale.service was running: restarted."
    elif [ "$ENABLE_MIHOMO_CLIENT" = "1" ] && [ -z "$CLIENT_ROOT" ]; then
      systemctl enable --now mihomo-tailscale.service
      echo "mihomo-tailscale.service enabled and started."
    else
      cat <<'NEXT_STEPS'
Validate-only install complete. The client service is NOT started.
This host must not be the exit node.
Enable:
  sudo systemctl enable --now mihomo-tailscale.service
  or: ~/mihomo-tailscale-client.sh start
Rollback:
  sudo systemctl disable --now mihomo-tailscale.service
NEXT_STEPS
    fi
    ;;
  sysv)
    INIT_DST="$(prefix_path /etc/init.d/mihomo-tailscale)"
    install -d -m 0755 "$(dirname "$INIT_DST")"
    install -m 0755 "$SCRIPT_DIR/mihomo-tailscale.init" "$INIT_DST"
    if [ -z "$CLIENT_ROOT" ] && command -v update-rc.d >/dev/null 2>&1; then
      update-rc.d mihomo-tailscale defaults >/dev/null
    fi
    echo "SysVinit script installed: $INIT_DST"
    echo "MX Linux: service mihomo-tailscale start|stop|status"
    install_control "$CLIENT_DIR/control.sh" sysv "$CLIENT_DIR" "$MIHOMO_BIN"
    if [ -n "$SHORTCUT_HOME" ]; then
      if [ ! -d "$SHORTCUT_HOME" ]; then
        install -d -m 0755 "$SHORTCUT_HOME"
      fi
      install_control "$SHORTCUT_HOME/mihomo-tailscale-client.sh" sysv "$CLIENT_DIR" "$MIHOMO_BIN"
      echo "Home shortcut: $SHORTCUT_HOME/mihomo-tailscale-client.sh"
    fi
    if [ "$ENABLE_MIHOMO_CLIENT" = "1" ] && [ -z "$CLIENT_ROOT" ]; then
      service mihomo-tailscale start
      echo "mihomo-tailscale started through service."
    else
      cat <<'NEXT_STEPS'
Validate-only install complete. The client service is NOT started.
MX Linux / sysVinit:
  sudo service mihomo-tailscale start
  sudo service mihomo-tailscale status
Rollback:
  sudo service mihomo-tailscale stop
NEXT_STEPS
    fi
    ;;
  android)
    CONTROL_DST="$CLIENT_DIR/control.sh"
    install_control "$CONTROL_DST" android "$CLIENT_DIR" "$MIHOMO_BIN"
    SERVICE_D="$(prefix_path /data/adb/service.d)"
    install -d -m 0755 "$SERVICE_D"
    install -m 0755 "$SCRIPT_DIR/android-service.sh" "$SERVICE_D/mihomo-tailscale.sh"
    echo "Android client dir: $CLIENT_DIR"
    echo "Magisk service.d hook: $SERVICE_D/mihomo-tailscale.sh"
    ANDROID_SHORTCUT=""
    ANDROID_SHORTCUT_NOEXEC=0
    SDCARD="$(prefix_path /sdcard)"
    SDCARD_PARENT="$(dirname "$SDCARD")"
    if [ -d "$SDCARD" ] && [ -w "$SDCARD" ]; then
      ANDROID_SHORTCUT="$SDCARD/mihomo-tailscale-client.sh"
      ANDROID_SHORTCUT_NOEXEC=1
    elif [ ! -e "$SDCARD" ] && [ -w "$SDCARD_PARENT" ] && mkdir -p "$SDCARD" && [ -w "$SDCARD" ]; then
      ANDROID_SHORTCUT="$SDCARD/mihomo-tailscale-client.sh"
      ANDROID_SHORTCUT_NOEXEC=1
    elif [ -n "$SHORTCUT_HOME" ] && { [ -d "$SHORTCUT_HOME" ] && [ -w "$SHORTCUT_HOME" ] || { [ ! -e "$SHORTCUT_HOME" ] && [ -w "$(dirname "$SHORTCUT_HOME")" ]; }; }; then
      ANDROID_SHORTCUT="$SHORTCUT_HOME/mihomo-tailscale-client.sh"
    fi
    if [ -n "$ANDROID_SHORTCUT" ]; then
      install_control "$ANDROID_SHORTCUT" android "$CLIENT_DIR" "$MIHOMO_BIN" "$ANDROID_SHORTCUT_NOEXEC"
      echo "Home shortcut: $ANDROID_SHORTCUT"
    else
      echo "WARN: no writable home/shared-storage path for a shortcut" >&2
    fi
    if [ "$ENABLE_MIHOMO_CLIENT" = "1" ] && [ -z "$CLIENT_ROOT" ]; then
      /system/bin/sh "$CONTROL_DST" start
    else
      cat <<'NEXT_STEPS'
Validate-only install complete. The Android client is NOT started.
Full root is required. Place an Android Mihomo binary at MIHOMO_BIN if needed.
Start:
  su -c '/data/adb/mihomo-client/control.sh start'
  or tap/run the home shortcut mihomo-tailscale-client.sh
Rollback:
  su -c '/data/adb/mihomo-client/control.sh stop'
NEXT_STEPS
    fi
    ;;
esac
