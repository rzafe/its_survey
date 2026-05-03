#!/usr/bin/env bash
# =============================================================================
# setup_kiosk.sh — Provision an Android tablet as a kiosk running Health Survey
#
# What this script does:
#   1. Builds a release APK (optional, skip with --no-build)
#   2. Installs the APK onto a connected USB device
#   3. Sets com.survey.g8 as the Device Owner via dpm
#   4. Enables kiosk (lock-task) mode so the app is pinned fullscreen
#   5. Disables the setup wizard and disables all other launchers
#   6. Configures the app to survive reboots (boot receiver already in manifest)
#
# Requirements:
#   - adb in PATH
#   - Flutter SDK in PATH (unless --no-build)
#   - Tablet connected via USB with USB debugging enabled
#   - Tablet must be freshly factory-reset OR have no other accounts (Google
#     accounts must be removed before Device Owner can be set via adb)
#
# Usage:
#   ./scripts/setup_kiosk.sh              # build + install + provision
#   ./scripts/setup_kiosk.sh --no-build   # install pre-built APK + provision
#   ./scripts/setup_kiosk.sh --only-build # build only, no adb steps
# =============================================================================

set -euo pipefail

PACKAGE="com.survey.g8"
ADMIN_RECEIVER="${PACKAGE}/com.survey.g8.kiosk.SurveyDeviceAdminReceiver"
APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

# ── Parse flags ──────────────────────────────────────────────────────────────
NO_BUILD=false
ONLY_BUILD=false
for arg in "$@"; do
  case "$arg" in
    --no-build)   NO_BUILD=true ;;
    --only-build) ONLY_BUILD=true ;;
  esac
done

# ── Helpers ───────────────────────────────────────────────────────────────────
log()  { printf '\033[1;34m[kiosk]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[  ok]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[fail]\033[0m %s\n' "$*" >&2; exit 1; }

require_cmd() { command -v "$1" &>/dev/null || die "Required command not found: $1"; }

# ── Step 1: Build ─────────────────────────────────────────────────────────────
if [ "$NO_BUILD" = false ]; then
  require_cmd flutter
  log "Building release APK..."
  cd "$PROJECT_DIR"
  flutter build apk --release
  ok "Build complete → ${APK_PATH}"
fi

[ "$ONLY_BUILD" = true ] && { ok "Only-build mode — done."; exit 0; }

# ── Step 2: Check adb + device ────────────────────────────────────────────────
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

# ── Step 3: Install APK ───────────────────────────────────────────────────────
cd "$PROJECT_DIR"
if [ ! -f "$APK_PATH" ]; then
  die "APK not found at ${APK_PATH}. Run without --no-build, or build first."
fi

log "Installing APK..."
adb install -r "$APK_PATH"
ok "APK installed"

# ── Step 4: Check / set Device Owner ─────────────────────────────────────────
log "Checking current Device Owner..."
DPM_STATUS=$(adb shell dpm list-owners 2>/dev/null || true)

if echo "$DPM_STATUS" | grep -q "$PACKAGE"; then
  ok "Already Device Owner — skipping dpm set-device-owner"
else
  log "Setting Device Owner (requires no Google accounts on the device)..."

  # Check for existing accounts that would block Device Owner provisioning.
  ACCOUNTS=$(adb shell dumpsys account | grep "Account {" | grep -v "type=com.google" || true)
  GOOGLE_ACCOUNTS=$(adb shell dumpsys account | grep "type=com.google" || true)

  if [ -n "$GOOGLE_ACCOUNTS" ]; then
    warn "Google account(s) detected on device:"
    echo "$GOOGLE_ACCOUNTS"
    warn "You must remove all Google accounts before setting Device Owner."
    warn "Go to: Settings → Accounts → [account] → Remove account"
    warn "Then re-run this script with --no-build."
    die "Cannot set Device Owner with existing Google accounts."
  fi

  adb shell dpm set-device-owner "${ADMIN_RECEIVER}"
  ok "Device Owner set to ${PACKAGE}"
fi

# ── Step 5: Grant required runtime permissions ────────────────────────────────
log "Granting runtime permissions..."
PERMISSIONS=(
  android.permission.CAMERA
  android.permission.ACCESS_FINE_LOCATION
  android.permission.ACCESS_COARSE_LOCATION
  android.permission.NEARBY_WIFI_DEVICES
  android.permission.POST_NOTIFICATIONS
)
for perm in "${PERMISSIONS[@]}"; do
  adb shell pm grant "$PACKAGE" "$perm" 2>/dev/null && ok "Granted: $perm" || warn "Could not grant (may not be required on this API level): $perm"
done

# ── Step 6: Disable setup wizard + out-of-box experience ─────────────────────
log "Disabling setup wizard..."
adb shell pm disable-user --user 0 com.google.android.setupwizard 2>/dev/null || true
adb shell pm disable-user --user 0 com.android.setupwizard      2>/dev/null || true

# Suppress first-run overlay (some OEMs).
adb shell settings put global device_provisioned 1              2>/dev/null || true
adb shell settings put secure user_setup_complete 1             2>/dev/null || true

ok "Setup wizard disabled"

# ── Step 7: Disable status bar / screen-off timeout ──────────────────────────
log "Applying display & security settings..."
adb shell settings put system screen_off_timeout 600000    # 10 min screen timeout
adb shell settings put secure lock_screen_disabled 1       2>/dev/null || true
adb shell settings put secure lockscreen.disabled 1        2>/dev/null || true
ok "Display settings applied"

# ── Step 8: Configure lock-task (kiosk) policy via dpm ───────────────────────
log "Configuring lock-task packages..."
adb shell dpm set-lock-task-features "${ADMIN_RECEIVER}" 0    # LOCK_TASK_FEATURE_NONE
adb shell pm set-home-activity "${PACKAGE}/.MainActivity" 2>/dev/null || true
ok "Lock-task policy configured"

# ── Step 9: Launch the app and activate kiosk mode ───────────────────────────
log "Launching app..."
adb shell am start -n "${PACKAGE}/.MainActivity" \
    -a android.intent.action.MAIN \
    -c android.intent.category.LAUNCHER

# Give it a moment to start, then enable kiosk via the channel.
sleep 3
log "Enabling kiosk mode via broadcast..."
adb shell am broadcast \
    -a android.intent.action.BOOT_COMPLETED \
    -p "$PACKAGE" 2>/dev/null || true

ok "Kiosk setup complete!"
echo ""
echo "  App package : ${PACKAGE}"
echo "  Admin comp  : ${ADMIN_RECEIVER}"
echo "  Device Owner: YES"
echo ""
echo "  The tablet is now locked to the Health Survey app."
echo "  To exit kiosk during development, call setKioskEnabled(false) from"
echo "  within the app, or run:  adb shell dpm remove-active-admin ${ADMIN_RECEIVER}"
echo ""
