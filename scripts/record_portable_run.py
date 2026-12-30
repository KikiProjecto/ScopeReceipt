#!/usr/bin/env python3
"""Bind a portable verification run to its exact inputs and logs, never iOS results."""
from pathlib import Path
import datetime
import hashlib
import json
import re
import sys

ROOT = Path(__file__).resolve().parent.parent
RECEIPT = ROOT / 'evidence/build/portable-run.json'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def inputs():
    paths = set()
    for directory in ['App', 'Sources', 'Tests', 'NativeTests', 'UITests', 'scripts']:
        paths.update(p for p in (ROOT / directory).rglob('*') if p.is_file() and '__pycache__' not in p.parts)
    paths.update(ROOT / p for p in ['Package.swift', 'project.yml', 'research-models/economics.py', 'research-models/inputs.json', 'research-models/verify_package.py', 'docs/design/ScopeReceipt-UI.figcraft'])
    return {str(p.relative_to(ROOT)): digest(p) for p in sorted(paths)}


def main():
    mode = sys.argv[1]
    now = datetime.datetime.now().astimezone().isoformat()
    if mode == 'start':
        result = {'started_at': now, 'status': 'running', 'source_hashes': inputs(), 'scope': 'Portable Swift package tests/release build plus Apple-source syntax, generated-project configuration, UI/design static checks and offline model. Not an Apple SDK build.'}
    else:
        result = json.loads(RECEIPT.read_text())
        if mode == 'fail':
            result.update(status='failed', finished_at=now)
        else:
            assert mode == 'finish' and result['status'] == 'running'
            assert result['source_hashes'] == inputs(), 'Verification inputs changed during the run; rerun against stable inputs.'
            logs = ['swift-version.txt', 'swift-test.log', 'swift-release.log', 'xcodegen.log', 'apple-syntax.log', 'configuration-checks.json', 'ui-contract-checks.json', 'design-structure-checks.json', 'economics-check.json']
            log_paths = [ROOT / 'evidence/build' / name for name in logs]
            assert all(p.is_file() for p in log_paths)
            tests = (ROOT / 'evidence/build/swift-test.log').read_text()
            passed = re.search(r'Test run with (\d+) tests in (\d+) suites passed', tests)
            assert passed, 'No Swift Testing passing-run summary'
            assert 'Build complete!' in (ROOT / 'evidence/build/swift-release.log').read_text()
            result.update(status='passed', finished_at=now, portable_tests=int(passed[1]), portable_suites=int(passed[2]),
                          log_hashes={str(p.relative_to(ROOT)): digest(p) for p in log_paths},
                          native_typecheck='NOT RUN — no Apple SDK', native_tests='NOT RUN', native_runtime='NOT RUN')
    RECEIPT.parent.mkdir(parents=True, exist_ok=True)
    RECEIPT.write_text(json.dumps(result, indent=2) + '\n')
    print(f"Portable verification receipt: {result['status']}")


if __name__ == '__main__':
    main()
