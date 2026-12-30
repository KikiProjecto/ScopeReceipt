#!/usr/bin/env python3
"""Offline product configuration/isolation checks. NOT an iOS build or UI test."""
from pathlib import Path
import json
import plistlib
import re
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent

def main():
    checks = []
    info = plistlib.loads((ROOT / 'App/Info.plist').read_bytes())
    assert info['NSCameraUsageDescription']
    assert not any(k in info for k in ['NSLocationWhenInUseUsageDescription', 'NSMicrophoneUsageDescription', 'NSContactsUsageDescription', 'NSPhotoLibraryUsageDescription'])
    checks.append('Camera-only usage text; selected picker requires no blanket library/contact/location/mic permission')
    ent = plistlib.loads((ROOT / 'App/ScopeReceipt.entitlements').read_bytes())
    assert ent == {'com.apple.developer.default-data-protection': 'NSFileProtectionComplete'}
    privacy = plistlib.loads((ROOT / 'App/Resources/PrivacyInfo.xcprivacy').read_bytes())
    assert privacy['NSPrivacyTracking'] is False and privacy['NSPrivacyCollectedDataTypes'] == []
    assert 'NSPrivacyAccessedAPICategoryFileTimestamp' in str(privacy)
    checks.append('Complete default data-protection entitlement; no tracking/collection declaration; required-reason declarations present (policy audit still required)')
    project = (ROOT / 'ScopeReceipt.xcodeproj/project.pbxproj').read_text()
    assert 'IPHONEOS_DEPLOYMENT_TARGET = 18.0;' in project
    assert 'SWIFT_VERSION = 6.0;' in project
    assert 'SWIFT_STRICT_CONCURRENCY = complete;' in project
    assert 'XCLocalSwiftPackageReference' in project
    assert 'XCRemoteSwiftPackageReference' not in project
    for path in (ROOT / 'App').rglob('*.swift'):
        assert path.name in project, f'Not in generated project: {path}'
    for path in list((ROOT / 'NativeTests').glob('*.swift')) + list((ROOT / 'UITests').glob('*.swift')):
        assert path.name in project, f'Not in native test target: {path}'
    assert 'PrivacyInfo.xcprivacy' in project and 'Assets.xcassets' in project
    checks.append('App, unit/UI test source membership; local-only package, iOS18, Swift6 strict settings')
    scheme = ET.parse(ROOT / 'ScopeReceipt.xcodeproj/xcshareddata/xcschemes/ScopeReceipt.xcscheme')
    assert len(scheme.findall('.//TestableReference')) == 2
    checks.append('Shared native scheme includes both unit and UI test targets')
    sources = '\n'.join(p.read_text() for p in (ROOT / 'App').rglob('*.swift'))
    assert not re.search(r'\b(URLSession|WKWebView|StoreKit|CloudKit|Firebase|Adapty|RevenueCat)\b', sources)
    assert 'cloudKitDatabase: .none' in sources
    assert 'context.autosaveEnabled = false' in sources
    assert 'context.rollback()' in sources and 'DeletionTask(jobID:' in sources
    assert 'Operator-recorded. Not independently verified.' in sources
    checks.append('No app-network/billing/cloud SDK code; explicit local persistence, rollback, deletion tombstone and provenance markers')
    storage = (ROOT / 'App/Persistence/AppStorage.swift').read_text()
    assert 'ProtectedFiles.ensureRealDirectory(support, message: Self.unsafeStorageMessage)' in storage
    assert 'ProtectedFiles.validateTree(at: support, message: Self.unsafeStorageMessage)' in storage
    for name in ['records.store', 'records.store-wal', 'records.store-shm', 'records.store-journal']:
        assert f'"{name}"' in storage
    assert 'ProtectedFiles.entryExists(file), ProtectedFiles.realFileSize(file) == nil' in storage
    assert 'ProtectedFiles.requireRealDirectory(support, message: Self.unsafeStorageMessage)' in storage
    assert 'ProtectedFiles.protect(support)' in storage
    assert 'ProtectedFiles.isRealDirectory(entry)' in storage
    assert 'ProtectedFiles.realFileSize(entry) != nil' in storage
    assert 'let container = try ModelContainer(for: schema, configurations: [configuration])' in storage
    assert storage.index('ProtectedFiles.validateTree(at: support') < storage.index('let container = try ModelContainer(')
    assert 'removeItem' not in storage and 'destroy' not in storage
    checks.append('AppStorage validates app-owned storage tree and store files before SwiftData opens; links/special entries fail without record reset')
    from PIL import Image
    with Image.open(ROOT / 'App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png') as icon:
        assert icon.size == (1024,1024) and icon.mode == 'RGB'
    for path in (ROOT / 'App/Resources').rglob('*.json'): json.loads(path.read_text())
    checks.append('1024px opaque app icon and asset JSON parse')
    # ScopeReceipt must not depend on a sibling project. The dated sibling fingerprint file is
    # retained as an informational historical snapshot only; unrelated sibling edits do not gate us.
    baseline = json.loads((ROOT / 'evidence/afterkeep-preservation-baseline.json').read_text())
    product_paths = [ROOT / 'App', ROOT / 'Sources', ROOT / 'Tests', ROOT / 'NativeTests', ROOT / 'UITests',
                     ROOT / 'Package.swift', ROOT / 'project.yml', ROOT / 'ScopeReceipt.xcodeproj']
    product_files = []
    for path in product_paths:
        if path.is_file():
            product_files.append(path)
        elif path.is_dir():
            product_files.extend(p for p in path.rglob('*') if p.is_file())
    scanned = 0
    references = []
    for path in sorted(product_files):
        try:
            text = path.read_text(encoding='utf-8')
        except UnicodeDecodeError:
            continue
        scanned += 1
        if re.search(r'afterkeep', text, re.IGNORECASE):
            references.append(str(path.relative_to(ROOT)))
    assert not references, f'Afterkeep references in ScopeReceipt product/config/test files: {references}'
    checks.append(f'ScopeReceipt product/config/test files ({scanned}) contain no Afterkeep references; historical sibling snapshot is informational only')
    result = {'checks': checks, 'checks_passed': len(checks), 'native_typecheck': 'NOT RUN: no Apple SDK/xcodebuild', 'native_runtime': 'NOT RUN',
              'afterkeep_isolation': {'scanned_files': scanned, 'afterkeep_references': references},
              'afterkeep_historical_snapshot': {'captured_at': baseline.get('captured_at'), 'files': len(baseline['files'])}}
    (ROOT / 'evidence/build/configuration-checks.json').write_text(json.dumps(result, indent=2)+'\n')
    print(json.dumps(result, indent=2))

if __name__ == '__main__': main()
