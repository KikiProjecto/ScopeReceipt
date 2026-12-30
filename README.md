# ScopeReceipt

**Arrival scope choices, kept with their exact local version.**

**Status: approved Stage A implemented as native iOS source. 56 portable Swift tests in 8 suites pass; the portable release build and Xcode project generation pass. Native iOS compilation, simulator/device execution and release readiness are NOT verified on this Linux host.** This is not a shipped app or proven profitable business.

Project location: `/home/kiki/Developments/appleDev/IOS/ScopeReceipt/`. The compatibility symlink `/home/kiki/appleDev/IOS/ScopeReceipt` points here. Separate from Afterkeep; no Afterkeep code has been repurposed. The configuration audit enforces ScopeReceipt isolation by scanning product, configuration and test files for Afterkeep references. The earlier sibling-fingerprint preservation gate was retired so unrelated Afterkeep edits cannot gate ScopeReceipt; the dated sibling fingerprint file is retained as an informational historical snapshot only.

## Implemented Stage A
- Local jobs, editable drafts, archive/search, synthetic sample and explicit saves.
- Start a fresh request from reusable original-scope and exclusions wording. Customer/reference, arrival notes, extra work, prices, timing, photos, versions and reply notes are not copied; the new draft stays unsaved until the operator saves it.
- Original scope, arrival exception, extra-work price/time versus original-scope exclusions. Checked USD integer cents, no tax/invoice engine.
- Selected still photos from camera, Photos picker or Files; six/version, 20 MiB/source and 40 MP limits. Protected app-owned sources and metadata-stripped JPEG derivatives. Pending/failed selection states and relaunch journal recovery.
- Immutable numbered versions, preserving selected photos/captions/order and exact amounts.
- Append-only **operator-recorded outside-reply notes**, always tied to a frozen version; not independently verified customer approval.
- Local paginated PDF, schema-versioned JSON and selected JPEG-copy export through the system share sheet. Missing selected files fail rather than silently omit. JSON is not a restore/archive format.
- Per-job and all-local-data deletion with committed cleanup tombstones; retry notices. Help/privacy and non-destructive store-open/save errors.
- Native navigation, forms, system typography/Dynamic Type and labeled controls; actual accessibility/device review remains required.

**Not built:** server/customer approval link, login, cloud sync, billing, CRM, invoice/payment collection, analytics, deployment or external pilot. Stage B remains separately gated. A file export, frozen version or operator note does not prove consent, identity, delivery, legal enforceability or payment.

## Run the portable verification here

```sh
cd /home/kiki/Developments/appleDev/IOS/ScopeReceipt
./scripts/verify.sh
```

Uses the existing Swiftly Swift 6.4.2 toolchain when `swift` is not on PATH. Runs actual portable tests/release compilation, Xcode generation, Apple-source **syntax-only parsing**, configuration/isolation checks, static UI/design contracts and deterministic research-model arithmetic. A hash-bound run receipt prevents old logs from being mistaken for verification of changed source. No iOS execution is inferred.

- [Implementation verification](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/implementation-verification.json)
- [Portable test log](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/build/swift-test.log)
- [Configuration and isolation checks](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/build/configuration-checks.json)
- [Acceptance matrix](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/acceptance-matrix.md)
- [Next-phase gates and commercial validation plan](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/next-phase-plan.md)

## UI/UX design and review

- [Editable FigCraft design](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/ScopeReceipt-UI.figcraft): 28 light states, 28 dark counterparts, three compact/enlarged-text specimens and reusable components.
- [Design gallery](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/design-gallery.html) and [coverage / intentional limits](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/design-coverage.md).
- [Brand and design system](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/design-system.md), [interactive HTML prototype](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/scopereceipt-design-system.html) and [refreshed FigCraft companion](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/ScopeReceipt-Design-System.figcraft).
- [Source review and fixes](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/reviews/ui-review.md).
- Persistent form labels, inline amount errors, saved/unsaved feedback, safe cancellation, accessible control IDs and an explained bottom Save note action are implemented in SwiftUI source.
- Refreshed SwiftUI design tokens, spring motion with reduced-motion fallbacks, translucent bottom bars with Reduce Transparency support, shared card/secondary-button styles, brand mark and new app icon are implemented in source.
- The refreshed FigCraft companion adds a logo system (symbol tones, compact tiles, horizontal/stacked/reversed lockups), 12 control families with 11 editable text properties, and four 393 × 852 phone specimens. See the [brand and design system](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/design-system.md) and [exports](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/exports/refresh).

These are source and static design deliverables, not iOS screenshots, a running presenter, or a claim that native accessibility/UI tests passed. The HTML prototype is the interactive design companion; it does not replace native runtime verification.

## Build on an actual Mac

Requirements: supported Xcode with iOS18+ SDK, Swift6 language-mode support, XcodeGen2.49+ and an available iPhone simulator. No external runtime package dependencies. The checked-in project opens directly; `project.yml` is the reproducible source.

```sh
cd /path/to/ScopeReceipt
xcodegen generate
open ScopeReceipt.xcodeproj
# Select ScopeReceipt and an installed iPhone simulator, then Build/Test.
# Or record unit/UI test results with:
DESTINATION='platform=iOS Simulator,id=<available-simulator-UDID>' ./scripts/verify-ios.sh
```

The bundle identifier `local.scopereceipt.app` and unsigned simulator setup are development defaults. Signing, team, App Store name, support/privacy publication and distribution require separate setup/authorization. No certificate/account actions were performed. A Mac was not linked during this build.

## Architecture & build record

- [Approved design (historical proposal text retained)](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/superpowers/specs/2026-12-23-scopereceipt-design.md)
- [Implementation plan](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/superpowers/plans/2026-12-23-stage-a-implementation.md)
- [Integration contract](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/engineering/interfaces.md)
- [Build ledger / decisions](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/engineering/build-ledger.md)
- [Native QA runbook](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/native-qa-runbook.md)
- [Architecture notes](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/engineering/architecture.md)

SwiftData stores schema-versioned aggregates with explicit saves/rollback; image bytes live separately behind a journal. Job deletion commits a cleanup tombstone before removing files. No automatic store reset. Complete OS file protection is configured, not a custom encryption scheme. Native backup/restore and locked-device behavior remain unverified.

The imported source may include sensitive metadata. Sharing uses selected re-encoded derivatives; no source-byte sharing or redaction editor. Prepared exports survive a share session and are purged on next cold launch or job deletion; already-shared copies remain outside the app. Device backups may include app data.

## Research and commercial limits

The ten-stream study is complete; it was not restarted. Research supports a **bounded validation experiment**, not market whitespace or guaranteed profitability. Proposed USD19/month pricing is unvalidated and **no billing is implemented**. Base modeled first-year results after recurring founder labor are negative; the acquisition-recovery gate fails under current assumptions.

- [Focused research](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/research/research-brief.md)
- [Sources](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/research/sources.md)
- [Economics](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/research/economics.md)
- [Validation / stop criteria](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/validation-protocol.md)
- [Original all-ten report](/home/kiki/Developments/appleDev/research/ios-opportunities-2026-12-23/deliverables/deep-research-ios-app-opportunities-2026-12-23.md)

No interviews, real client records, field trials, purchases, accounts, deployment, payments, campaigns or outreach were performed. Firecrawl was unavailable. Context7 quota was exceeded; official Apple DocC JSON was retrieved directly for bounded API checks. Actual provider token/billing totals were not exposed and are not invented.

Historical planning evidence is preserved separately: [planning verification](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/planning-verification.json). Its no-scaffold assertions describe the earlier stage, not the current source tree.
