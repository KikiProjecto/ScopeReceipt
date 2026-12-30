#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if ! command -v swift >/dev/null && [[ -f "$HOME/.local/share/swiftly/env.sh" ]]; then
  # Swiftly's generated PATH adapter expects a normal shell without nounset.
  set +u; source "$HOME/.local/share/swiftly/env.sh"; set -u
fi
mkdir -p evidence/build
python3 scripts/record_portable_run.py start
trap 'code=$?; if [[ $code -ne 0 ]]; then python3 scripts/record_portable_run.py fail; fi' EXIT
swift --version | tee evidence/build/swift-version.txt
swift test 2>&1 | tee evidence/build/swift-test.log
swift build -c release 2>&1 | tee evidence/build/swift-release.log
xcodegen generate 2>&1 | tee evidence/build/xcodegen.log
find App NativeTests UITests -name '*.swift' -print0 | xargs -0 swiftc -frontend -parse > evidence/build/apple-syntax.log 2>&1
python3 scripts/check_configuration.py
python3 scripts/check_ui_contracts.py | tee evidence/build/ui-contract-checks.json
python3 scripts/check_design_artifact.py | tee evidence/build/design-structure-checks.json
python3 research-models/economics.py > evidence/build/economics-check.json
python3 scripts/record_portable_run.py finish
python3 research-models/verify_package.py
printf '\nPortable checks complete. Apple parsing above is SYNTAX ONLY. Native compilation/device QA NOT RUN.\n'
