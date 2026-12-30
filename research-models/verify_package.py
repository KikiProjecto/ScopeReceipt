#!/usr/bin/env python3
"""Current offline implementation-package audit. Historical planning checks are separate."""
from pathlib import Path
from urllib.parse import unquote, urlsplit, urlunsplit
import ast
import datetime
import hashlib
import json
import re
import shutil
import sys

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / 'evidence/implementation-verification.json'


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    checks = []
    required = ['README.md', 'Package.swift', 'project.yml', 'ScopeReceipt.xcodeproj/project.pbxproj',
                'docs/design/ScopeReceipt-UI.figcraft', 'docs/design/design-coverage.md',
                'docs/engineering/skills-and-tools.md', 'docs/reviews/ui-review.md',
                'docs/validation/native-qa-runbook.md', 'evidence/build/portable-run.json']
    assert all((ROOT / name).is_file() for name in required)
    checks.append('Current native-source/design/documentation artifacts exist; planning-only checks are not reused')
    parsed = {}
    for directory in ['App/Resources', 'docs', 'evidence', 'research-models']:
        for path in (ROOT / directory).rglob('*.json'):
            parsed[str(path.relative_to(ROOT))] = json.loads(path.read_text())
    for directory in ['scripts', 'research-models']:
        for path in (ROOT / directory).glob('*.py'):
            ast.parse(path.read_text(), filename=str(path))
    checks.append('Delivered JSON and Python sources parse (no native typecheck inferred)')
    run = parsed['evidence/build/portable-run.json']
    assert run['status'] == 'passed'
    assert all((ROOT / name).is_file() and sha(ROOT / name) == digest for name, digest in run['source_hashes'].items())
    assert all(sha(ROOT / name) == digest for name, digest in run['log_hashes'].items())
    checks.append('Successful portable-run input/log hashes match the delivered source and evidence')
    sources = parsed['docs/research/sources.json']['sources']
    def canon(url):
        parts = urlsplit(url)
        return urlunsplit((parts.scheme, parts.netloc.lower(), parts.path.rstrip('/'), parts.query, ''))
    ids = {row['id'] for row in sources}
    assert len(ids) == len(sources) == len({canon(row['url']) for row in sources}) == 15
    checks.append('15 historical focused-research source IDs are unique; no claim of new demand evidence')
    broken = []
    for path in [ROOT / 'README.md', *(ROOT / 'docs').rglob('*.md')]:
        text = path.read_text()
        assert set(re.findall(r'\bSR\d{2}\b', text)) <= ids, path
        for target in re.findall(r'\]\((/[^\n)]+)\)', text):
            clean = unquote(target.split('#', 1)[0])
            clean = re.sub(r':\d+(?::\d+)?$', '', clean)
            if clean != str(OUTPUT) and not Path(clean).exists():
                broken.append([str(path.relative_to(ROOT)), target])
    assert not broken, broken
    checks.append('Current and historical Markdown source IDs/local absolute links resolve')
    model = parsed['evidence/build/economics-check.json']
    assert model['inherited_arithmetic_checks'] == 56 and model['cohort_gate']['six_month_gate_passes'] is False
    inputs = parsed['research-models/inputs.json']
    assert sha(Path(inputs['provenance']['source_path'])) == inputs['provenance']['source_sha256']
    checks.append('56 inherited model arithmetic checks and preserved inputs; failed commercial recovery gate retained')
    config = parsed['evidence/build/configuration-checks.json']
    ui = parsed['evidence/ui-review/ui-contract-checks.json']
    design = parsed['evidence/ui-review/design-structure-checks.json']
    assert config['checks_passed'] == 8
    isolation = config['afterkeep_isolation']
    assert not isolation['afterkeep_references'], isolation['afterkeep_references']
    assert ui['checks_passed'] == len(ui['checks']) == 13 and len(ui['authored_native_ui_scenarios']) == 9
    assert design['sha256'] == sha(ROOT / 'docs/design/ScopeReceipt-UI.figcraft')
    assert not (design['containment_errors'] or design['destination_errors'] or design['cross_theme_routes'])
    assert all(sha(ROOT / name) == digest for name, digest in design['export_hashes'].items())
    checks.append('Configuration, UI-source contracts, design structure and all 60 PNG export fingerprints are consistent')
    baseline = parsed['evidence/afterkeep-preservation-baseline.json']
    checks.append(f"ScopeReceipt product/config/test isolation holds ({isolation['scanned_files']} files scanned, no Afterkeep references); historical sibling snapshot is informational only")
    result = {'verified_at': datetime.datetime.now().astimezone().isoformat(),
              'status': 'Stage A source and editable UI companion delivered; portable/static checks passed. Native iOS verification and release readiness NOT established.',
              'checks_passed': checks, 'portable_tests': run['portable_tests'], 'portable_suites': run['portable_suites'],
              'native_typecheck': 'NOT RUN — Linux host, no Apple SDK/xcodebuild', 'native_unit_ui_tests': 'NOT RUN', 'native_runtime_device_accessibility': 'NOT RUN',
              'design': {'light_states': design['light_states'], 'dark_states': design['dark_states'], 'adaptive_specimens': design['adaptive_specimens'], 'native_presenter_playback': 'NOT RUN'},
              'afterkeep_isolation': {'scanned_files': isolation['scanned_files'], 'afterkeep_references': isolation['afterkeep_references']},
              'afterkeep_historical_snapshot': {'captured_at': baseline.get('captured_at'), 'files_checked': len(baseline['files'])},
              'commercial_validation': 'None. No customers, payments or field retention measured.',
              'toolchain_paths': {name: shutil.which(name) for name in ['swift', 'xcodegen', 'xcodebuild', 'python3']},
              'provider_token_usage': None, 'actual_provider_charges': None,
              'usage_note': 'Provider token/billing events were not exposed. Unknown is not zero; no estimates substituted.',
              'portable_run_receipt': str(ROOT / 'evidence/build/portable-run.json')}
    OUTPUT.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    main()
