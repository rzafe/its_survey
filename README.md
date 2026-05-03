# survey_project

Survey Project

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

Kiosk Setup Script
scripts/setup_kiosk.sh

Run this once after building the APK:

# Full build + provision
./scripts/setup_kiosk.sh

# If APK already built
./scripts/setup_kiosk.sh --no-build

# Build only, no adb steps
./scripts/setup_kiosk.sh --only-build

What it does:

Builds release APK with `flutter build apk --release`
Installs via `adb install`
Sets your app as Device Owner via `dpm set-device-owner` (required for true kiosk, which blocks back/home/settings)
Grants all required runtime permissions silently
Disables the Android setup wizard
Sets screen timeout and disables the lock screen
Configures `LOCK_TASK_FEATURE_NONE` (no status bar, no notifications, no home button)
Launches the app

One requirement: The tablet must have no Google accounts signed in before running, otherwise `dpm set-device-owner` will fail. Remove them via `Settings > Accounts` first.

Full Kiosk Reinstall Script
scripts/reinstall_kiosk.sh

Use this when the tablet is already in kiosk/device-owner mode and you want to fully remove the old app package before installing the new APK:

./scripts/reinstall_kiosk.sh

If the APK is already built:

./scripts/reinstall_kiosk.sh --no-build
