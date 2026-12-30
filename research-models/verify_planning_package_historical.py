#!/usr/bin/env python3
"""Read-only/offline artifact checks except writing this package's verification result."""
from pathlib import Path
from urllib.parse import urlsplit, urlunsplit, unquote
import ast
import datetime
import hashlib
import json
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    checks = []
    required = ['README.md', 'docs/research/research-brief.md', 'docs/research/sources.json',
                'docs/research/sources.md', 'docs/research/economics.md',
                'docs/research/comparison.html',
                'docs/superpowers/specs/2026-12-23-scopereceipt-design.md',
                'docs/validation/validation-protocol.md', 'docs/validation/acceptance-matrix.md',
                'docs/reviews/design-builder-check.md', 'research-models/inputs.json',
                'research-models/economics.py', 'research-models/economics.json',
                'research-models/monthly.csv', 'evidence/servicem8-feature-audit.json']
    assert all((ROOT / p).is_file() for p in required)
    checks.append('Required research/design/model artifacts exist')
    parsed = {}
    for p in ROOT.rglob('*.json'):
        parsed[str(p.relative_to(ROOT))] = json.loads(p.read_text())
    checks.append('All JSON artifacts parse')
    for p in (ROOT / 'research-models').glob('*.py'):
        ast.parse(p.read_text(), filename=str(p))
    checks.append('Research-script Python syntax parses; no native compilation inferred')
    ledger = parsed['docs/research/sources.json']
    sources = ledger['sources']
    ids = {s['id'] for s in sources}
    def canon(u):
        p = urlsplit(u)
        return urlunsplit((p.scheme, p.netloc.lower(), p.path.rstrip('/'), p.query, ''))
    assert len(sources) == len(ids) == len({canon(s['url']) for s in sources}) == 15
    assert all(s['accessed_date'] == '2026-12-23' for s in sources)
    assert all(s['direct_audit']['status'] == 200 for s in sources)
    assert all(not s['hands_on_product_test'] for s in sources)
    checks.append('15 unique primary-source records/dates/transport statuses; hands-on limitation retained')
    for p in ROOT.rglob('*.md'):
        text = p.read_text()
        for found in re.findall(r'\bSR\d{2}\b', text):
            assert found in ids, (p, found)
    checks.append('Source IDs in Markdown resolve (range endpoints included)')
    broken = []
    for p in ROOT.rglob('*.md'):
        text = p.read_text()
        for target in re.findall(r'\]\((/[^\n)]+)\)', text):
            path = unquote(target.split('#', 1)[0])
            # This file is produced at the end of the same check.
            if path == str(ROOT / 'evidence/verification.json'):
                continue
            if not Path(path).exists():
                broken.append((str(p.relative_to(ROOT)), target))
    assert not broken, broken
    checks.append('All absolute local Markdown file links resolve')
    inputs = parsed['research-models/inputs.json']
    parent = Path(inputs['provenance']['source_path'])
    assert sha(parent) == inputs['provenance']['source_sha256']
    checks.append('Inherited economics source fingerprint matches preserved parent file')
    outputs = [ROOT / 'research-models/economics.json', ROOT / 'research-models/monthly.csv']
    before = [sha(p) for p in outputs]
    run = subprocess.run([sys.executable, str(ROOT / 'research-models/economics.py')],
                         check=True, text=True, capture_output=True)
    summary = json.loads(run.stdout)
    assert before == [sha(p) for p in outputs]
    assert summary['inherited_arithmetic_checks'] == 56
    assert summary['cohort_gate']['six_month_gate_passes'] is False
    checks.append('Offline model deterministically reproduces output; 56 inherited arithmetic checks pass')
    design = ROOT / 'docs/superpowers/specs/2026-12-23-scopereceipt-design.md'
    review = (ROOT / 'docs/reviews/design-builder-check.md').read_text()
    assert sha(design) in review
    assert 'nothing important left' in review
    checks.append('Independent builder-check record matches reviewed design bytes')
    baseline = parsed['evidence/afterkeep-preservation-baseline.json']
    repo = Path(baseline['repo'])
    changed = [rel for rel, expected in baseline['files'].items()
               if not (repo / rel).is_file() or sha(repo / rel) != expected]
    assert not changed, changed
    checks.append(f"{len(baseline['files'])} pre-existing Afterkeep changed/untracked files unchanged since this continuation's baseline")
    forbidden = [str(p.relative_to(ROOT)) for p in ROOT.rglob('*')
                 if p.suffix in ('.swift', '.xcodeproj', '.xcworkspace') or p.name in ('.git', 'Package.swift', 'project.yml')]
    assert not forbidden, forbidden
    checks.append('No product scaffold, Swift application files, Xcode project or Git initialization')
    results = dict(verified_at=datetime.datetime.now().astimezone().isoformat(),
                   status='Planning-package checks passed; design approval pending; application not built',
                   checks_passed=checks,
                   canonical_primary_source_records=15,
                   origin_http_successes=15,
                   native_application_tests='NOT RUN — no application scaffold; no swift/xcodebuild on PATH',
                   toolchain={c: shutil.which(c) for c in ['swift', 'xcodebuild', 'xcodegen', 'python3', 'git']},
                   external_mutations='None — no account creation, purchases, deployment, outreach or campaigns',
                   demand_validation='None — no interviews, real field usage, payments or retention',
                   original_research_workers='Not restarted',
                   design_check='One bounded read-only native reviewer; not a new market workstream',
                   afterkeep_preservation=dict(files_checked=len(baseline['files']), differences=changed),
                   model_arithmetic_checks=summary['inherited_arithmetic_checks'],
                   model_six_month_gate_passes=False,
                   provider_token_usage=None, actual_provider_charges=None,
                   usage_note='Provider events/billing totals not exposed; no estimates substituted for actual usage.',
                   files={str(p.relative_to(ROOT)): sha(p) for p in sorted(ROOT.rglob('*'))
                          if p.is_file() and p != ROOT / 'evidence/verification.json'})
    (ROOT / 'evidence/verification.json').write_text(json.dumps(results, indent=2) + '\n')
    print(json.dumps({'status': results['status'], 'package_checks': len(checks),
                      'source_records': 15, 'arithmetic_checks': 56,
                      'afterkeep_files_unchanged': len(baseline['files']),
                      'native_tests': results['native_application_tests']}, indent=2))


if __name__ == '__main__':
    main()
