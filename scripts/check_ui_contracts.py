#!/usr/bin/env python3
"""Static UI source contracts and token arithmetic. Does NOT run or typecheck iOS UI."""
from pathlib import Path
import datetime
import json
import re

ROOT = Path(__file__).resolve().parent.parent

def read(path):
    return (ROOT / path).read_text()

def luminance(rgb):
    values = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb]
    return sum(a * b for a, b in zip(values, [0.2126, 0.7152, 0.0722]))

def contrast(a, b):
    values = sorted([luminance(a), luminance(b)])
    return (values[1] + 0.05) / (values[0] + 0.05)

def asset(name):
    data = json.loads(read(f'App/Resources/Assets.xcassets/{name}.colorset/Contents.json'))
    return {'Dark' if c.get('appearances') else 'Light': tuple(float(c['color']['components'][p]) for p in ['red', 'green', 'blue']) for c in data['colors']}

def main():
    checks = []
    design = read('App/Design/ReceiptDesign.swift')
    assert 'if lines.upperBound == 1' in design
    assert 'TextField(prompt, text: $text)' in design
    assert 'axis: .vertical' in design and '.accessibilityLabel(title)' in design
    assert '.frame(minHeight: ReceiptDesign.controlHeight)' in design
    checks.append('Persistent input labels; default single-line initializer; multiline opt-in; minimum input height in source')
    assert 'ReceiptPrimaryButtonStyle: ButtonStyle' in design and 'OnAccentColor' in design
    accents, foregrounds = asset('AccentColor'), asset('OnAccentColor')
    ratios = {mode: contrast(accents[mode], foregrounds[mode]) for mode in accents}
    assert all(value >= 4.5 for value in ratios.values()), ratios
    checks.append('Explicit enabled primary-button foreground/accent token pairs exceed 4.5:1 in both asset modes; not a device pixel audit')
    assert '@Environment(\\.accessibilityReduceMotion)' in design
    assert '.scaleEffect(!reduceMotion && configuration.isPressed ? 0.985 : 1)' in design
    assert 'animation(reduceMotion ? .linear(duration: 0.08)' in design
    checks.append('Primary press feedback is brief, has a reduced-motion alternative, and does not alter action semantics')
    quote = read('App/Design/QuoteOptionCard.swift')
    assert 'does not imply' in quote or 'never implies' in quote
    assert 'struct QuoteOptionCard: View' in quote
    assert '.accessibilityElement(children: .combine)' in quote
    assert '.accessibilityLabel("Choice \\(letter)' in quote
    checks.append('Reusable quote comparison card keeps both choices neutral and reads as one neutral VoiceOver element')
    badge = read('App/Design/ReceiptStatusBadge.swift')
    assert '.accessibilityElement(children: .combine)' in badge and 'Label(title, systemImage: symbol)' in badge
    checks.append('Job status badges pair text and symbol; color is supplementary')
    reply = read('App/Features/ReplyNoteView.swift')
    assert '@State private var choice: ReplyChoice?' in reply and '@State private var channel: ReplyChannel?' in reply
    assert '|| !replyCode.isEmpty || !note.isEmpty || choice != nil || channel != nil || confirmed' in reply
    assert '.interactiveDismissDisabled(hasEdits)' in reply and 'if hasEdits { showDiscard = true }' in reply
    assert '.safeAreaInset(edge: .bottom)' in reply and '.disabled(!canSave)' in reply
    assert 'guard canSave, let choice, let channel' in reply
    checks.append('Outside-reply selections initially nil; all edited values participate in explicit-discard/swipe guard; bottom Save note and handler retain validation')
    jobs = read('App/Features/JobsView.swift')
    assert 'onDismiss: revealCreatedRequest' in jobs
    reveal = jobs.split('private func revealCreatedRequest()', 1)[1].split('private func status', 1)[0]
    assert reveal.index('store.jobs.contains') < reveal.index('archived = false') < reveal.index('search = ""')
    checks.append('New-request reveal resets filters only after matching saved ID exists; cancel does not unconditionally reset')
    detail = read('App/Features/JobDetailView.swift')
    assert 'job.start-similar' in detail and 'startingPointForNewJob()' in detail
    editor = read('App/Features/JobEditorView.swift')
    assert 'Only original-scope and exclusions text was copied.' in editor
    draft = read('Sources/ScopeReceiptCore/ScopeDraft.swift')
    template = draft.split('public func startingPointForNewJob()', 1)[1].split('public func validateForSave()', 1)[0]
    assert 'draft.baseline = baseline' in template and 'draft.exclusions = exclusions' in template
    assert 'draft.reference =' not in template and 'draft.customerName =' not in template
    assert 'draft.photos =' not in template and 'originalQuote =' not in template and 'extraCharge =' not in template
    checks.append('Similar-request flow copies only reusable scope/exclusion text; no identity, pricing, visit notes or photo selection enters the new unsaved draft')
    ui = read('UITests/ScopeReceiptUITests.swift')
    cases = re.findall(r'func (test\w+)\(', ui)
    assert len(cases) == 9 and len(set(cases)) == len(cases), cases
    assert 'choice.label.contains("Choose explicitly")' in ui and 'channel.label.contains("Choose channel")' in ui
    sources = '\n'.join(p.read_text() for p in (ROOT / 'App').rglob('*.swift'))
    used = set(re.findall(r'\["((?:jobs|editor|reply|review|version|job|message)\.[^"\n]+)"\]', ui))
    declared = set(re.findall(r'(?:accessibilityIdentifier\(|identifier: )"([^"\n]+)"', sources))
    assert not used - declared, sorted(used - declared)
    checks.append(f'{len(cases)} native UI scenarios authored; {len(used)} referenced control IDs found in app source (UI tests NOT RUN)')
    version = read('App/Features/VersionDetailView.swift')
    assert version.index('Section("Outside-reply notes")') < version.index('ScopeSummary(version:')
    assert 'No remote approval service' in version and 'not verified identity or remote decisions' in version
    assert 'record IDs and any outside-reply notes' in version
    assert 'Review everything above before sharing.' in version
    help_view = read('App/Features/HelpView.swift')
    assert 'job/customer identifiers, outside-reply notes and selected image copies' in help_view
    assert 'Review private notes and identifiers before sharing.' in help_view
    checks.append('Version reply provenance/action precedes long summary; local-only meaning retained in source')
    message = read('App/Features/CustomerMessageView.swift')
    assert 'job?.versions.last?.id == version.id' in version
    assert 'CustomerRequest(job: store.record(jobID), versionID: versionID)' in message
    assert 'version.replyCode' in detail and 'version.replyCode' in reply
    assert 'version.replyCode' in version and 'version.earlier' in version
    assert 'testEarlierVersionKeepsRecordsButCannotStartNewMessage' in cases
    checks.append('Latest-only message entry, exact version lookup and reply code on history, detail and outside-note screens')
    preview = message.split('private struct CustomerMessagePreview: View', 1)[1]
    assert 'Text(verbatim: request.text)' in preview and 'ShareLink(item: request.text)' in preview
    assert preview.count('ShareLink(') == 1 and '.lineLimit(nil)' in preview
    assert not any(token in message for token in ('addReply(', 'recordReply(', 'UIPasteboard', 'ActivitySheet(', 'ExportCoordinator.', 'store.save('))
    assert 'testCustomerPreviewUsesFrozenTextAndCloseLeavesReplyEmpty' in cases
    checks.append('Plain-text preview and sole share item use the same request text; no automatic clipboard, record export or reply write in this screen')
    summary = read('App/Features/ReviewView.swift')
    assert 'Compare both choices' in summary and summary.count('QuoteOptionCard(') == 2
    assert 'Neither choice is selected or approved.' in summary
    assert '.sensoryFeedback(.success, trigger: frozenID != nil)' in summary
    checks.append('Review/frozen summaries use adjacent neutral Choice A/B cards and success feedback fires only after freeze state changes')
    assert 'No remote approval service' in read('App/Features/HelpView.swift')
    result = {'checked_at': datetime.datetime.now().astimezone().isoformat(), 'method': 'Static source assertions and WCAG token arithmetic only', 'checks_passed': len(checks), 'checks': checks, 'enabled_primary_contrast': {k:round(v, 3) for k,v in ratios.items()}, 'authored_native_ui_scenarios': cases, 'native_typecheck': 'NOT RUN', 'native_ui_tests': 'NOT RUN', 'device_accessibility': 'NOT RUN'}
    (ROOT / 'evidence/ui-review/ui-contract-checks.json').write_text(json.dumps(result, indent=2)+'\n')
    print(json.dumps(result, indent=2))

if __name__ == '__main__':
    main()
