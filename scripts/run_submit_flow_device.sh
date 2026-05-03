##!/usr/bin/env bash
#set -euo pipefail
#
#ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
#cd "$ROOT_DIR"
#
#TARGET_NAME="${1:-SM A556E}"
#
#RED='\033[0;31m'
#GREEN='\033[0;32m'
#YELLOW='\033[1;33m'
#NC='\033[0m'
#
#log() { printf "%b\n" "${YELLOW}[submit-flow]${NC} $1"; }
#ok() { printf "%b\n" "${GREEN}[submit-flow] $1${NC}"; }
#fail() { printf "%b\n" "${RED}[submit-flow] $1${NC}"; }
#
#if ! command -v flutter >/dev/null 2>&1; then
#  fail "Flutter not found in PATH."
#  exit 1
#fi
#
#log "Resolving test device for: ${TARGET_NAME}"
#DEVICES_OUT="$(flutter devices 2>&1 || true)"
#
#DEVICE_ID="$(printf "%s\n" "$DEVICES_OUT" \
#  | awk -v target="$TARGET_NAME" 'BEGIN{IGNORECASE=1} $0 ~ target && $0 ~ /•/ {print $0}' \
#  | head -n 1 \
#  | awk -F '•' '{gsub(/^ +| +$/, "", $2); print $2}')"
#
#if [[ -z "${DEVICE_ID:-}" ]]; then
#  fail "Device not found: ${TARGET_NAME}"
#  echo "Available devices:"
#  echo "$DEVICES_OUT"
#  exit 1
#fi
#
#log "Using device ID: ${DEVICE_ID}"
#
#log "Running pub get"
#flutter pub get
#
#log "Running integration submit flow test"
#flutter test integration_test/submit_flow_test.dart -d "$DEVICE_ID" -r expanded
#
#ok "Submit flow test completed on ${TARGET_NAME}."
