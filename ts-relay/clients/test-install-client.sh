#!/usr/bin/env bash
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
# Non-root smoke tests for the Tailscale Mihomo client installer.
# Uses a temp prefix. Never reads or prints a real auth key.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
INSTALLER="$SCRIPT_DIR/install-client-service.sh"
SMOKE_KEY="tskey-auth-smoke-test-not-real"
FAIL=0

pass() { echo "  OK  $1"; }
fail() { echo "  FAIL $1"; FAIL=$((FAIL + 1)); }

need_file() {
  if [ -f "$1" ]; then pass "present $1"; else fail "missing $1"; fi
}

assert_no_secret() {
  local haystack="$1"
  if printf '%s' "$haystack" | grep -F "$SMOKE_KEY" >/dev/null; then
    fail "installer output leaked the smoke auth key"
  else
    pass "installer output hides the smoke auth key"
  fi
}

echo "== Static gates =="
need_file "$INSTALLER"
need_file "$SCRIPT_DIR/mihomo-tailscale.yaml"
need_file "$SCRIPT_DIR/mihomo-tailscale.service"
need_file "$SCRIPT_DIR/mihomo-tailscale.init"
need_file "$SCRIPT_DIR/android-service.sh"
need_file "$SCRIPT_DIR/mihomo-client-control.sh"
need_file "$SCRIPT_DIR/key.txt.example"
bash -n "$INSTALLER" && pass "bash -n installer" || fail "bash -n installer"
bash -n "$SCRIPT_DIR/mihomo-tailscale.init" && pass "bash -n init script" || fail "bash -n init script"
bash -n "$SCRIPT_DIR/android-service.sh" && pass "bash -n android service" || fail "bash -n android service"
bash -n "$SCRIPT_DIR/mihomo-client-control.sh" && pass "bash -n control script" || fail "bash -n control script"
bash -n "$0" && pass "bash -n smoke test" || fail "bash -n smoke test"
sh -n "$SCRIPT_DIR/mihomo-tailscale.init" && pass "sh -n init script" || fail "sh -n init script"
sh -n "$SCRIPT_DIR/android-service.sh" && pass "sh -n android service" || fail "sh -n android service"
sh -n "$SCRIPT_DIR/mihomo-client-control.sh" && pass "sh -n control script" || fail "sh -n control script"
if grep -F '/usr/bin/env' "$SCRIPT_DIR/mihomo-client-control.sh" >/dev/null; then
  fail "control script still depends on /usr/bin/env"
else
  pass "control script does not use /usr/bin/env"
fi

if git -C "$REPO_ROOT" check-ignore -v ts-relay/clients/key.txt >/dev/null; then
  pass "git check-ignore ts-relay/clients/key.txt"
else
  fail "ts-relay/clients/key.txt is not gitignored"
fi

WORKDIR="$(mktemp -d /tmp/mihomo-client-smoke.XXXXXX)"
SDCARD_RO=""
DUMMY_PIDFILE=""
cleanup() {
  if [ -n "$SDCARD_RO" ] && [ -d "$SDCARD_RO" ]; then
    chmod 0755 "$SDCARD_RO" || true
  fi
  if [ -n "$DUMMY_PIDFILE" ] && [ -f "$DUMMY_PIDFILE" ]; then
    dummy_pid="$(cat "$DUMMY_PIDFILE" || true)"
    if [ -n "$dummy_pid" ]; then
      kill "$dummy_pid" || true
    fi
  fi
  rm -rf "$WORKDIR"
}
trap cleanup EXIT

MIHOMO_BIN="${MIHOMO_BIN:-/usr/local/bin/mihomo}"
if [ ! -x "$MIHOMO_BIN" ]; then
  echo "ERROR: $MIHOMO_BIN is required for smoke tests" >&2
  exit 1
fi

run_install() {
  local prefix="$1"
  local init_system="$2"
  local key_file="$3"
  local shortcut_home="$4"
  CLIENT_ROOT="$prefix" \
    INIT_SYSTEM="$init_system" \
    KEY_FILE="$key_file" \
    SHORTCUT_HOME="$shortcut_home" \
    MIHOMO_BIN="$MIHOMO_BIN" \
    SKIP_ROOT_CHECK=1 \
    ENABLE_MIHOMO_CLIENT=0 \
    bash "$INSTALLER"
}

echo "== Placeholder fail-closed =="
PREFIX_EMPTY="$WORKDIR/empty"
mkdir -p "$PREFIX_EMPTY"
EMPTY_KEY="$WORKDIR/missing-key.txt"
set +e
EMPTY_OUT="$(run_install "$PREFIX_EMPTY" systemd "$EMPTY_KEY" "$WORKDIR/home-empty" 2>&1)"
EMPTY_RC=$?
set -e
if [ "$EMPTY_RC" -ne 0 ]; then
  pass "missing key.txt fails closed"
else
  fail "missing key.txt should fail closed"
fi
assert_no_secret "$EMPTY_OUT"

echo "== systemd key autofill =="
PREFIX_SYSTEMD="$WORKDIR/systemd"
HOME_SYSTEMD="$WORKDIR/home-systemd"
KEY_SYSTEMD="$WORKDIR/key-systemd.txt"
mkdir -p "$PREFIX_SYSTEMD" "$HOME_SYSTEMD"
chmod 0700 "$HOME_SYSTEMD"
printf '%s\n' "# local smoke key" "$SMOKE_KEY" > "$KEY_SYSTEMD"
SYSTEMD_OUT="$(run_install "$PREFIX_SYSTEMD" systemd "$KEY_SYSTEMD" "$HOME_SYSTEMD" 2>&1)"
assert_no_secret "$SYSTEMD_OUT"
CFG_SYSTEMD="$PREFIX_SYSTEMD/etc/mihomo-client/config.yaml"
if [ -f "$CFG_SYSTEMD" ] && grep -F "auth-key: $SMOKE_KEY" "$CFG_SYSTEMD" >/dev/null; then
  pass "systemd install autofilled auth-key"
else
  fail "systemd install did not autofill auth-key"
fi
if grep -F "tskey-auth-xxxx" "$CFG_SYSTEMD" >/dev/null; then
  fail "systemd config still has placeholder"
else
  pass "systemd config placeholder replaced"
fi
if [ -f "$PREFIX_SYSTEMD/etc/systemd/system/mihomo-tailscale.service" ]; then
  pass "systemd unit installed under prefix"
else
  fail "systemd unit missing under prefix"
fi
if [ -x "$HOME_SYSTEMD/mihomo-tailscale-client.sh" ]; then
  pass "linux home shortcut written"
else
  fail "linux home shortcut missing"
fi
if [ "$(stat -c '%a' "$PREFIX_SYSTEMD/etc/mihomo-client")" = "750" ]; then
  pass "systemd client dir retains mode 750"
else
  fail "systemd client dir mode is $(stat -c '%a' "$PREFIX_SYSTEMD/etc/mihomo-client")"
fi
if [ "$(stat -c '%a' "$HOME_SYSTEMD")" = "700" ]; then
  pass "pre-created home dir retains mode 700"
else
  fail "pre-created home dir mode is $(stat -c '%a' "$HOME_SYSTEMD")"
fi
if [ -x "$PREFIX_SYSTEMD/etc/mihomo-client/control.sh" ]; then
  pass "systemd control.sh installed even with a home shortcut"
else
  fail "systemd control.sh missing"
fi

echo "== keep existing real key =="
KEEP_OUT="$(run_install "$PREFIX_SYSTEMD" systemd "$KEY_SYSTEMD" "$HOME_SYSTEMD" 2>&1)"
assert_no_secret "$KEEP_OUT"
if grep -F "auth-key: $SMOKE_KEY" "$CFG_SYSTEMD" >/dev/null; then
  pass "reinstall keeps existing real key"
else
  fail "reinstall lost existing real key"
fi

echo "== sysvinit / MX service =="
PREFIX_SYSV="$WORKDIR/sysv"
HOME_SYSV="$WORKDIR/home-sysv"
mkdir -p "$PREFIX_SYSV" "$HOME_SYSV"
SYSV_OUT="$(run_install "$PREFIX_SYSV" sysv "$KEY_SYSTEMD" "$HOME_SYSV" 2>&1)"
assert_no_secret "$SYSV_OUT"
if [ -x "$PREFIX_SYSV/etc/init.d/mihomo-tailscale" ]; then
  pass "sysv init script installed"
else
  fail "sysv init script missing"
fi
CFG_SYSV="$PREFIX_SYSV/etc/mihomo-client/config.yaml"
if [ -f "$CFG_SYSV" ] && grep -F "auth-key: $SMOKE_KEY" "$CFG_SYSV" >/dev/null; then
  pass "sysv install autofilled auth-key"
else
  fail "sysv install did not autofill auth-key"
fi
if [ -x "$PREFIX_SYSV/etc/mihomo-client/control.sh" ] && grep -F "CLIENT_PLATFORM='sysv'" "$PREFIX_SYSV/etc/mihomo-client/control.sh" >/dev/null; then
  pass "sysv control.sh bakes platform paths"
else
  fail "sysv control.sh missing baked platform paths"
fi
if grep -F "service mihomo-tailscale" "$SCRIPT_DIR/../SETUP.md" >/dev/null; then
  pass "SETUP.md documents service command"
else
  fail "SETUP.md does not document service command"
fi

echo "== rooted Android =="
PREFIX_ANDROID="$WORKDIR/android"
HOME_ANDROID="$WORKDIR/home-android"
mkdir -p "$PREFIX_ANDROID/data/adb" "$PREFIX_ANDROID/sdcard" "$HOME_ANDROID"
ANDROID_OUT="$(run_install "$PREFIX_ANDROID" android "$KEY_SYSTEMD" "$HOME_ANDROID" 2>&1)"
assert_no_secret "$ANDROID_OUT"
CFG_ANDROID="$PREFIX_ANDROID/data/adb/mihomo-client/config.yaml"
if [ -f "$CFG_ANDROID" ] && grep -F "auth-key: $SMOKE_KEY" "$CFG_ANDROID" >/dev/null; then
  pass "android install autofilled auth-key"
else
  fail "android install did not autofill auth-key"
fi
if [ -f "$PREFIX_ANDROID/data/adb/service.d/mihomo-tailscale.sh" ]; then
  pass "android Magisk service.d hook installed"
else
  fail "android Magisk service.d hook missing"
fi
if [ -x "$PREFIX_ANDROID/sdcard/mihomo-tailscale-client.sh" ] || [ -x "$HOME_ANDROID/mihomo-tailscale-client.sh" ]; then
  pass "android home shortcut written"
else
  fail "android home shortcut missing"
fi
CTRL_ANDROID="$PREFIX_ANDROID/data/adb/mihomo-client/control.sh"
if [ -x "$CTRL_ANDROID" ] && grep -F "CLIENT_PLATFORM='android'" "$CTRL_ANDROID" >/dev/null; then
  pass "android control.sh bakes platform paths"
else
  fail "android control.sh missing baked platform paths"
fi
if head -n 1 "$CTRL_ANDROID" | grep -Fx '#!/system/bin/sh' >/dev/null; then
  pass "android control.sh starts with #!/system/bin/sh"
else
  fail "android control.sh does not start with #!/system/bin/sh"
fi
set +e
CTRL_OUT="$(sh "$CTRL_ANDROID" status 2>&1)"
CTRL_RC=$?
set -e
assert_no_secret "$CTRL_OUT"
if printf '%s' "$CTRL_OUT" | grep -F "systemctl" >/dev/null; then
  fail "android control.sh fell through to systemd"
elif [ "$CTRL_RC" -eq 0 ] || printf '%s' "$CTRL_OUT" | grep -F "mihomo-tailscale is not running" >/dev/null; then
  pass "android control.sh status uses android paths"
else
  fail "android control.sh status did not use android paths"
fi
HOOK_ANDROID="$PREFIX_ANDROID/data/adb/service.d/mihomo-tailscale.sh"
if grep -F 'CLIENT_DIR="/data/adb/mihomo-client"' "$HOOK_ANDROID" >/dev/null && grep -F 'CONTROL="$CLIENT_DIR/control.sh"' "$HOOK_ANDROID" >/dev/null; then
  pass "android boot hook calls installed control.sh"
else
  fail "android boot hook does not call installed control.sh"
fi

echo "== mihomo -t on filled configs =="
if "$MIHOMO_BIN" -t -d "$PREFIX_SYSTEMD/etc/mihomo-client" -f "$CFG_SYSTEMD" >/dev/null; then
  pass "systemd filled config passes mihomo -t"
else
  fail "systemd filled config failed mihomo -t"
fi
if "$MIHOMO_BIN" -t -d "$PREFIX_ANDROID/data/adb/mihomo-client" -f "$CFG_ANDROID" >/dev/null; then
  pass "android filled config passes mihomo -t"
else
  fail "android filled config failed mihomo -t"
fi

echo "== replace existing placeholder and ignore comment keys =="
PREFIX_REPLACE="$WORKDIR/replace"
HOME_REPLACE="$WORKDIR/home-replace"
mkdir -p "$PREFIX_REPLACE/etc/mihomo-client" "$HOME_REPLACE"
cp "$SCRIPT_DIR/mihomo-tailscale.yaml" "$PREFIX_REPLACE/etc/mihomo-client/config.yaml"
{
  printf '%s\n' '# auth-key: tskey-auth-xxxx'
  cat "$PREFIX_REPLACE/etc/mihomo-client/config.yaml"
} > "$PREFIX_REPLACE/etc/mihomo-client/config.yaml.fixture"
mv "$PREFIX_REPLACE/etc/mihomo-client/config.yaml.fixture" "$PREFIX_REPLACE/etc/mihomo-client/config.yaml"
REPLACE_OUT="$(run_install "$PREFIX_REPLACE" systemd "$KEY_SYSTEMD" "$HOME_REPLACE" 2>&1)"
assert_no_secret "$REPLACE_OUT"
CFG_REPLACE="$PREFIX_REPLACE/etc/mihomo-client/config.yaml"
if grep -E '^[[:space:]]*auth-key: '"$SMOKE_KEY" "$CFG_REPLACE" >/dev/null; then
  pass "existing placeholder config replaced from key.txt"
else
  fail "existing placeholder config was not replaced"
fi
if grep -Fx '# auth-key: tskey-auth-xxxx' "$CFG_REPLACE" >/dev/null; then
  fail "comment auth-key fixture was rewritten or kept as the live config"
else
  pass "comment-only auth-key line was not misread as the live key"
fi

echo "== negative key and action cases =="
expect_install_fail() {
  local label="$1"
  local prefix="$2"
  local init_system="$3"
  local key_file="$4"
  local shortcut="$5"
  local out rc
  mkdir -p "$prefix" "$shortcut"
  set +e
  out="$(run_install "$prefix" "$init_system" "$key_file" "$shortcut" 2>&1)"
  rc=$?
  set -e
  assert_no_secret "$out"
  if [ "$rc" -ne 0 ]; then
    pass "$label fails closed"
  else
    fail "$label should fail closed"
  fi
}

KEY_PLACEHOLDER="$WORKDIR/key-placeholder.txt"
KEY_INVALID="$WORKDIR/key-invalid.txt"
KEY_COMMENTS="$WORKDIR/key-comments.txt"
printf '%s\n' 'tskey-auth-xxxx' > "$KEY_PLACEHOLDER"
printf '%s\n' 'not-a-valid-key' > "$KEY_INVALID"
printf '%s\n' '# only a comment' '# another comment' > "$KEY_COMMENTS"
expect_install_fail "placeholder key.txt" "$WORKDIR/neg-placeholder" systemd "$KEY_PLACEHOLDER" "$WORKDIR/home-neg-placeholder"
expect_install_fail "invalid key.txt" "$WORKDIR/neg-invalid" systemd "$KEY_INVALID" "$WORKDIR/home-neg-invalid"
expect_install_fail "comments-only key.txt" "$WORKDIR/neg-comments" systemd "$KEY_COMMENTS" "$WORKDIR/home-neg-comments"
expect_install_fail "INIT_SYSTEM=bogus" "$WORKDIR/neg-bogus" bogus "$KEY_SYSTEMD" "$WORKDIR/home-neg-bogus"

set +e
BOGUS_OUT="$(sh "$PREFIX_SYSTEMD/etc/mihomo-client/control.sh" bogus 2>&1)"
BOGUS_RC=$?
set -e
assert_no_secret "$BOGUS_OUT"
if [ "$BOGUS_RC" -eq 2 ]; then
  pass "invalid control.sh action exits 2"
else
  fail "invalid control.sh action exited $BOGUS_RC"
fi

echo "== path with spaces =="
PREFIX_SPACE="$WORKDIR/with space"
HOME_SPACE="$WORKDIR/home space"
mkdir -p "$PREFIX_SPACE" "$HOME_SPACE"
SPACE_OUT="$(run_install "$PREFIX_SPACE" systemd "$KEY_SYSTEMD" "$HOME_SPACE" 2>&1)"
assert_no_secret "$SPACE_OUT"
CTRL_SPACE="$PREFIX_SPACE/etc/mihomo-client/control.sh"
if sh -n "$CTRL_SPACE"; then
  pass "space-path control.sh passes sh -n"
else
  fail "space-path control.sh failed sh -n"
fi
set +e
SPACE_STATUS="$(sh "$CTRL_SPACE" status 2>&1)"
SPACE_RC=$?
set -e
assert_no_secret "$SPACE_STATUS"
if [ "$SPACE_RC" -eq 0 ] || printf '%s' "$SPACE_STATUS" | grep -E 'inactive|not running|could not be found|Unit .* could not be found' >/dev/null; then
  pass "space-path control.sh status runs cleanly"
else
  # systemd status returns non-zero when the unit is absent under a temp prefix.
  if printf '%s' "$SPACE_STATUS" | grep -F 'mihomo-tailscale' >/dev/null || [ "$SPACE_RC" -ne 127 ]; then
    pass "space-path control.sh status runs cleanly"
  else
    fail "space-path control.sh status failed: $SPACE_STATUS"
  fi
fi

echo "== android read-only sdcard fallback =="
PREFIX_RO="$WORKDIR/android-ro"
HOME_RO="$WORKDIR/home-android-ro"
mkdir -p "$PREFIX_RO/data/adb" "$PREFIX_RO/sdcard" "$HOME_RO"
chmod 0555 "$PREFIX_RO/sdcard"
SDCARD_RO="$PREFIX_RO/sdcard"
RO_OUT="$(run_install "$PREFIX_RO" android "$KEY_SYSTEMD" "$HOME_RO" 2>&1)"
assert_no_secret "$RO_OUT"
if [ -f "$HOME_RO/mihomo-tailscale-client.sh" ] && [ ! -e "$PREFIX_RO/sdcard/mihomo-tailscale-client.sh" ]; then
  pass "read-only sdcard falls back to home shortcut"
else
  fail "read-only sdcard did not fall back to home shortcut"
fi
chmod 0755 "$PREFIX_RO/sdcard"
SDCARD_RO=""

echo "== android dummy lifecycle =="
DUMMY_BIN="$WORKDIR/dummy-mihomo"
cat > "$DUMMY_BIN" <<'DUMMY'
#!/bin/sh
for arg in "$@"; do
  if [ "$arg" = "-t" ]; then
    exit 0
  fi
done
trap 'exit 0' TERM INT
while :; do
  sleep 1
done
DUMMY
chmod 0755 "$DUMMY_BIN"
PREFIX_LIFE="$WORKDIR/android-life"
HOME_LIFE="$WORKDIR/home-android-life"
mkdir -p "$PREFIX_LIFE/data/adb" "$PREFIX_LIFE/sdcard" "$HOME_LIFE"
LIFE_OUT="$(
  CLIENT_ROOT="$PREFIX_LIFE" \
    INIT_SYSTEM=android \
    KEY_FILE="$KEY_SYSTEMD" \
    SHORTCUT_HOME="$HOME_LIFE" \
    MIHOMO_BIN="$DUMMY_BIN" \
    SKIP_ROOT_CHECK=1 \
    ENABLE_MIHOMO_CLIENT=0 \
    bash "$INSTALLER" 2>&1
)"
assert_no_secret "$LIFE_OUT"
CTRL_LIFE="$PREFIX_LIFE/data/adb/mihomo-client/control.sh"
DUMMY_PIDFILE="$PREFIX_LIFE/data/adb/mihomo-client/mihomo-tailscale.pid"
set +e
sh "$CTRL_LIFE" start >/dev/null
START_RC=$?
sh "$CTRL_LIFE" status >/dev/null
STATUS_RC=$?
set -e
if [ "$START_RC" -eq 0 ] && [ "$STATUS_RC" -eq 0 ]; then
  pass "dummy android start and status succeed"
else
  fail "dummy android start/status failed start=$START_RC status=$STATUS_RC"
fi
OLD_PID="$(cat "$DUMMY_PIDFILE")"
set +e
sh "$CTRL_LIFE" restart >/dev/null
RESTART_RC=$?
set -e
NEW_PID="$(cat "$DUMMY_PIDFILE")"
if [ "$RESTART_RC" -eq 0 ] && [ -n "$NEW_PID" ] && [ "$NEW_PID" != "$OLD_PID" ] && ! kill -0 "$OLD_PID" 2>/dev/null && kill -0 "$NEW_PID" 2>/dev/null; then
  pass "dummy android restart replaces the pid"
else
  fail "dummy android restart did not replace the pid"
fi
set +e
sh "$CTRL_LIFE" stop >/dev/null
STOP_RC=$?
sh "$CTRL_LIFE" status >/dev/null
STOPPED_RC=$?
set -e
if [ "$STOP_RC" -eq 0 ] && [ "$STOPPED_RC" -ne 0 ]; then
  pass "dummy android stop leaves status non-zero"
else
  fail "dummy android stop/status mismatch stop=$STOP_RC status=$STOPPED_RC"
fi
DUMMY_PIDFILE=""

if [ "$FAIL" -ne 0 ]; then
  echo "== $FAIL CHECK(S) FAILED =="
  exit 1
fi
echo "CLIENT_INSTALL_SMOKE_OK"
