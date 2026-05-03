#!/usr/bin/env bash
# This script is used to undo kiosk mode on the device.

set -euo pipefail

PACKAGE="com.survey.g8"
ADMIN_RECEIVER="${PACKAGE}/com.survey.g8.kiosk.SurveyDeviceAdminReceiver"

echo "Removing device owner and disabling kiosk mode..."
adb shell dpm remove-active-admin "${ADMIN_RECEIVER}"

echo "Opening home settings..."
adb shell am start -a android.settings.HOME_SETTINGS

echo "Dismissing keyguard..."
adb shell wm dismiss-keyguard

echo "Kiosk mode undo script finished."
