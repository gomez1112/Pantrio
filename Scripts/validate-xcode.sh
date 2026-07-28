#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT/Pantrio.xcodeproj"
SCHEME="Pantrio"
RESULTS="$ROOT/ValidationResults"
mkdir -p "$RESULTS"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild is required. Run this script on a Mac with Xcode 27 and the requested SDKs." >&2
  exit 1
fi

xcodebuild -project "$PROJECT" -scheme "$SCHEME" -resolvePackageDependencies

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build | tee "$RESULTS/ios-simulator-build.log"

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO \
  build | tee "$RESULTS/macos-build.log"

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  CODE_SIGNING_ALLOWED=NO \
  test | tee "$RESULTS/ios-tests.log"

echo "Xcode validation completed. Review warnings as well as failures before distribution."
