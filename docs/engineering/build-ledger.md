# Stage A build ledger — 2026-12-23

- User approval received; original proposed-design document preserved as historical spec.
- Parent native execution of core/persistence/UI; two bounded implementation workers own disjoint Apple media/export files. One whole-project fresh review after integration.
- Swift6.4.2 works after sourcing ~/.local/share/swiftly/env.sh. XcodeGen2.49.0 available. No xcodebuild/Apple SDK or linked Mac; native compilation and device tests cannot be reported passed.
- Context7 attempted; monthly quota exceeded. Official Apple docs retrieved via web.run for SwiftData, FileRepresentation, PhotosPicker/ImageIO and UIGraphicsPDFRenderer.
- Apple Design plus Avery design-system/uiux/absolute-rules read. Exact avery-apple absent; linked reference files absent. Apply available gates, report runtime limits.
- Ruling: UI uses native lists/forms/navigation and semantic system colors rather than web-derived Avery layout recipes; iPhone usability and Dynamic Type take precedence.
- Ruling: Native tests written before adapters but cannot run RED→GREEN without SDK. Portable tests must execute; source parsing never substitutes for native tests.
- Portable RED→GREEN: core money/snapshots/provenance suite12 tests, file durability/relaunch suite brings total17, import-session stale/cancel regression brings total19. Compilation errors for missing types captured in corresponding *-red.log; actual green Swift runs captured separately.
- Native persistence/UI tests authored before implementation but cannot execute without Apple SDK. XcodeGen project generated; all Apple source parses with Swift frontend (syntax only).
- Ruling: cancel is available while a cloud/photo provider is loading; file preparation itself completes atomically before dismissal. Stable import IDs prevent a late canceled load from clearing a newer import. Portable tests pin this race.

## UI/UX continuation and corrections — 2026-12-23T21:32:26.145844+07:00

- Canonical `avery-apple` and reference files were found; earlier absence statements were discovery errors, not current limits. Live FigCraft MCP is operational.
- Applied native-source form/cancellation/reveal/provenance fixes, explicit primary foreground assets and six authored UI scenarios. One completed independent review supplied two fixed findings; later changes received parent self-review.
- Delivered 28 light + 28 dark linked preset states, three adaptive specimens, component library and PNGs. Saved/reopened final native master and matched copy bytes; no missing font families, none embedded.
- Current verification is `scripts/verify.sh` plus `research-models/verify_package.py`. The previous no-scaffold checker and its results remain historical; no claim of iOS SDK/runtime success.
- [Design coverage](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/design-coverage.md), [review/failure ledger](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/reviews/ui-review.md), [implementation verification](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/implementation-verification.json).

## Final continuation verification — 2026-12-23T21:42:04.429787+07:00

- Final stable portable run: 25 tests / five suites, portable release build, generated Xcode project, syntax-only Apple parsing, configuration/UI/design/package checks pass. The XCTest zero-test header is not the Swift Testing result; the log separately records all 25 passing tests.
- Parent self-review also repaired the quoted-amount UI-test selector/scroll assumption. Native XCTest/UI tests remain NOT RUN.
- Exact immutable-baseline comparison saved; no Git history was invented. Design master/delivery hashes still match.
- Actual FigCraft export preview/render delivered inline. Native SDK/device/accessibility gates remain open; no release-ready claim or external distribution.

## Defect fixes and verification decoupling — 2026-12-28

- Fixed three defects found in continuation review. `ImportActivity.startPreparing` now rejects a duplicate start for the same pending import while it is already preparing. `JobRecord.validateIntegrity` rejects non-finite dates, a pending start time, duplicate media/version/pending/note IDs, pending IDs overlapping media IDs and pending failure text over 4,000 characters. `JobStore` persists launch export-cleanup failure messages across `reconcile()`, keeps per-entry cleanup failures non-fatal, reseeds recovered-state messages, and distinguishes a recovered durable asset from a genuinely unavailable pending import when the draft already holds six photos.
- Added regression tests for the duplicate preparation race and structural integrity validation. Further continuation fixes made `MediaFileStore.recover` finish a ready journal whose staging was not yet renamed, but only for complete, readable, symlink-free regular staged files matching the journal; incomplete or symlinked staging is never published. Export path checks now reject symlinked or dangling roots, per-job directories, publication parents and existing destinations before writing. The portable suite now contains 36 tests in 6 suites; `ReceiptPDFTests.symlinkedExportPathsAreRejected` covers the Apple-only export paths but is authored and NOT RUN on this Linux host.
- Replaced the Afterkeep sibling-fingerprint preservation gate with a ScopeReceipt isolation scan of product, configuration and test files. The dated sibling fingerprint file remains an informational historical snapshot only, so unrelated Afterkeep edits cannot gate this project. Afterkeep is a separate repository and was not modified.
- Reran `scripts/verify.sh` and `research-models/verify_package.py`: portable tests, release build, Xcode project generation, syntax-only Apple-source parsing, configuration/isolation checks, static UI/design checks and deterministic economics arithmetic. Native iOS compilation, native tests, simulator/device accessibility and release readiness remain NOT RUN.
- Refreshed README, validation protocol and acceptance matrix, corrected the native runbook's authored UI scenario count to nine, and added the grounded [next-phase plan](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/next-phase-plan.md). No interview, pilot, payment, deployment, outreach or spending occurred.
