#!/usr/bin/env bash
# =============================================================================
# reinstall_kiosk.sh — Fully replace the kiosk APK on a managed Android device
#
# What this script does:
#   1. Builds a release APK (optional, skip with --no-build)
#   2. Removes kiosk/device-owner state from the connected device
#   3. Uninstalls com.survey.g8 completely
#   4. Installs the new APK
#   5. Re-provisions Device Owner + kiosk settings
#   6. Launches the app back into kiosk mode
#
# Usage:
#   ./scripts/reinstall_kiosk.sh                              # build + reinstall + reprovision
#   ./scripts/reinstall_kiosk.sh --no-build                   # use default prebuilt APK, then reprovision
#   ./scripts/reinstall_kiosk.sh --no-build /path/to/app.apk  # use APK from a flash drive
# =============================================================================

set -euo pipefail

PACKAGE="com.survey.g8"
ADMIN_RECEIVER="${PACKAGE}/com.survey.g8.kiosk.SurveyDeviceAdminReceiver"
DEFAULT_APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
APK_PATH="${DEFAULT_APK_PATH}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

NO_BUILD=false
for arg in "$@"; do
  case "$arg" in
    --no-build) NO_BUILD=true ;;
    *)
      APK_PATH="$arg"
      ;;
  esac
done

log()  { printf '\033[1;34m[kiosk]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[  ok]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[fail]\033[0m %s\n' "$*" >&2; exit 1; }

require_cmd() { command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"; }

start_app() {
  adb shell am start -n "${PACKAGE}/.MainActivity" \
    -a android.intent.action.MAIN \
    -c android.intent.category.LAUNCHER >/dev/null 2>&1 || true
}

grant_runtime_permissions() {
  local permissions=(
    android.permission.CAMERA
    android.permission.ACCESS_FINE_LOCATION
    android.permission.ACCESS_COARSE_LOCATION
    android.permission.NEARBY_WIFI_DEVICES
    android.permission.POST_NOTIFICATIONS
  )

  log "Granting runtime permissions..."
  for perm in "${permissions[@]}"; do
    adb shell pm grant "$PACKAGE" "$perm" 2>/dev/null \
      && ok "Granted: $perm" \
      || warn "Could not grant (may not be required on this API level): $perm"
  done
}

apply_device_settings() {
  log "Disabling setup wizard..."
  adb shell pm disable-user --user 0 com.google.android.setupwizard 2>/dev/null || true
  adb shell pm disable-user --user 0 com.android.setupwizard 2>/dev/null || true
  adb shell settings put global device_provisioned 1 2>/dev/null || true
  adb shell settings put secure user_setup_complete 1 2>/dev/null || true
  ok "Setup wizard disabled"

  log "Applying display & security settings..."
  adb shell settings put system screen_off_timeout 600000
  adb shell settings put secure lock_screen_disabled 1 2>/dev/null || true
  adb shell settings put secure lockscreen.disabled 1 2>/dev/null || true
  ok "Display settings applied"

  log "Configuring lock-task packages..."
  adb shell dpm set-lock-task-features "${ADMIN_RECEIVER}" 0
  adb shell pm set-home-activity "${PACKAGE}/.MainActivity" 2>/dev/null || true
  ok "Lock-task policy configured"
}

ensure_can_set_device_owner() {
  local google_accounts
  google_accounts=$(adb shell dumpsys account | grep "type=com.google" || true)

  if [ -n "$google_accounts" ]; then
    warn "Google account(s) detected on device:"
    echo "$google_accounts"
    warn "You must remove all Google accounts before setting Device Owner."
    warn "Go to: Settings -> Accounts -> [account] -> Remove account"
    die "Cannot set Device Owner with existing Google accounts."
  fi
}

log "Preparing kiosk app reinstall..."

if [ "$NO_BUILD" = false ]; then
  require_cmd flutter
  log "Building release APK..."
  cd "$PROJECT_DIR"
  flutter build apk --release
  APK_PATH="${DEFAULT_APK_PATH}"
  ok "Build complete -> ${APK_PATH}"
fi

require_cmd adb

log "Waiting for adb device..."
adb wait-for-device

DEVICE_COUNT=$(adb devices | grep -c "device$" || true)
if [ "$DEVICE_COUNT" -eq 0 ]; then
  die "No adb device detected. Connect tablet via USB and enable USB debugging."
fi
if [ "$DEVICE_COUNT" -gt 1 ]; then
  warn "Multiple adb devices detected. Using the first one. Set \$ANDROID_SERIAL to target a specific device."
fi

cd "$PROJECT_DIR"
if [ ! -f "$APK_PATH" ]; then
  die "APK not found at ${APK_PATH}. Run without --no-build, or build first."
fi

log "Bringing app to foreground before teardown..."
start_app
sleep 2

log "Removing kiosk/device-owner state if present..."
adb shell am force-stop "$PACKAGE" 2>/dev/null || true
adb shell dpm remove-active-admin "${ADMIN_RECEIVER}" >/dev/null 2>&1 \
  && ok "Removed active admin/device owner" \
  || warn "Active admin was not removed (it may already be absent)."

log "Uninstalling existing app package..."
adb uninstall "$PACKAGE" >/dev/null 2>&1 \
  && ok "Package uninstalled" \
  || warn "Package was not installed or could not be removed cleanly."

log "Installing fresh APK..."
adb install "$APK_PATH"
ok "APK installed"

log "Checking current Device Owner..."
DPM_STATUS=$(adb shell dpm list-owners 2>/dev/null || true)
if echo "$DPM_STATUS" | grep -q "$PACKAGE"; then
  ok "Already Device Owner"
else
  log "Setting Device Owner..."
  ensure_can_set_device_owner
  adb shell dpm set-device-owner "${ADMIN_RECEIVER}"
  ok "Device Owner set to ${PACKAGE}"
fi

grant_runtime_permissions
apply_device_settings

log "Launching app..."
start_app
sleep 3

log "Enabling kiosk mode via broadcast..."
adb shell am broadcast \
  -a android.intent.action.BOOT_COMPLETED \
  -p "$PACKAGE" >/dev/null 2>&1 || true

ok "Kiosk reinstall complete!"
echo ""
echo "  App package : ${PACKAGE}"
echo "  Admin comp  : ${ADMIN_RECEIVER}"
echo "  Device Owner: YES"
echo ""
echo "  The previous kiosk app install was removed and the new APK is active."
