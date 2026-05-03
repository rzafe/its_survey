##!/usr/bin/env bash
#set -euo pipefail
#
#ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
#cd "$ROOT_DIR"
#
#RED='\033[0;31m'
#GREEN='\033[0;32m'
#YELLOW='\033[1;33m'
#NC='\033[0m'
#
#WITH_COVERAGE=0
#STRICT_ANALYZE=0
#
#for arg in "$@"; do
#  case "$arg" in
#    --coverage)
#      WITH_COVERAGE=1
#      ;;
#    --strict)
#      STRICT_ANALYZE=1
#      ;;
#    --help|-h)
#      cat <<'USAGE'
#Usage: scripts/run_mobile_tests.sh [--coverage] [--strict]
#
#Runs:
#1) flutter pub get
#2) flutter analyze
#3) flutter test
#
#Options:
#  --coverage   Generate coverage/lcov.info
#  --strict     Fail on analyze warnings/infos
#USAGE
#      exit 0
#      ;;
#    *)
#      echo "Unknown option: $arg"
#      echo "Use --help"
#      exit 1
#      ;;
#  esac
#done
#
#log() {
#  printf "%b\n" "${YELLOW}[mobile-test]${NC} $1"
#}
#
#ok() {
#  printf "%b\n" "${GREEN}[mobile-test] $1${NC}"
#}
#
#fail() {
#  printf "%b\n" "${RED}[mobile-test] $1${NC}"
#}
#
#run_step() {
#  local name="$1"
#  shift
#  log "Running: ${name}"
#  if "$@"; then
#    ok "Passed: ${name}"
#  else
#    fail "Failed: ${name}"
#    exit 1
#  fi
#}
#
#if ! command -v flutter >/dev/null 2>&1; then
#  fail "Flutter SDK is not installed or not in PATH."
#  exit 1
#fi
#
#run_step "flutter pub get" flutter pub get
#
#if [[ "$STRICT_ANALYZE" -eq 1 ]]; then
#  run_step "flutter analyze (strict)" flutter analyze
#else
#  run_step "flutter analyze (non-blocking warnings/infos)" flutter analyze --no-fatal-warnings --no-fatal-infos
#fi
#
#if [[ "$WITH_COVERAGE" -eq 1 ]]; then
#  run_step "flutter test --coverage" flutter test --coverage
#  ok "Coverage report generated at coverage/lcov.info"
#else
#  run_step "flutter test" flutter test
#fi
#
#ok "All mobile app checks passed."
