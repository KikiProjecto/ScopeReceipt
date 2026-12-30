#!/usr/bin/env bash
# Run on a Mac with Xcode, an installed iOS18+ simulator, and XcodeGen.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodebuild >/dev/null || { echo 'Requires an actual Mac with Xcode/Apple SDK.' >&2; exit 2; }
command -v xcodegen >/dev/null || { echo 'Install/use XcodeGen2.49+ on this Mac first.' >&2; exit 2; }
mkdir -p evidence/native
xcodebuild -version | tee evidence/native/xcode-version.txt
xcodegen generate
if [[ -z "${DESTINATION:-}" ]]; then
  echo 'Set DESTINATION to an available simulator, e.g. platform=iOS Simulator,id=<simulator-UDID> from xcrun simctl list devices available.' >&2
  xcrun simctl list devices available
  exit 2
fi
xcodebuild -project ScopeReceipt.xcodeproj -scheme ScopeReceipt \
  -destination "$DESTINATION" -derivedDataPath DerivedData \
  -resultBundlePath "evidence/native/Tests-$(date +%Y%m%d-%H%M%S).xcresult" \
  CODE_SIGNING_ALLOWED=NO test 2>&1 | tee evidence/native/xcode-test.log
