# Native QA runbook — required, NOT RUN here

This source build is not release-ready until actual native checks pass. Linux tests and parsing do not waive these checks.

## Record the environment
- Mac hardware, macOS, `xcodebuild -version`, `swift --version`, installed SDK and simulator/device versions.
- Project revision or source fingerprints and exact command. Save xcresult/logs under `evidence/native/`.
- Run `xcrun simctl list devices available`, choose a real installed destination, then `DESTINATION='platform=iOS Simulator,id=…' ./scripts/verify-ios.sh`.
- Fix typechecking/availability/Swift6-concurrency failures before any runtime pass claim. The default entitlement/signing behavior needs actual device validation.

## Automated native suites
- JobStoreTests: explicit save/reload, immutable version/outside notes, invalid-update preservation, targeted deletion.
- JobStoreRecoveryTests: stale canceled provider completion, whole-local-data deletion/prepared export removal.
- JobStoreWriteFailureTests: read-only DB write rejected without an invented saved job.
- MediaTests: still encodings/orientations, exact limits, unsupported/corrupt/animated media, metadata removal, no-overwrite paths, camera cancellation/fallback.
- ReceiptPDFTests: long text/Unicode/multi-page, selected photos, missing/corrupt media failures, JSON/provenance and safe protected publication/image exports.
- ScopeReceiptUITests: nine authored scenarios: synthetic create → review → freeze → explicit outside-reply save → cancel/confirm deletion; saved creation from Archived; unsaved creation preserves Archived; saved creation clears nonmatching search; outside-note discard preserves buffer until confirmed; help explains no remote approval and no data upload; similar-request creation copies only reusable scope text and starts unsaved; customer preview uses frozen text and closing it leaves the reply empty; an earlier version keeps its records but cannot start a new message. UI tests are not observed passing behavior. Native menu pickers, combined accessibility labels, keyboard avoidance and search-active navigation need exact SDK/runtime checks.

## Manual simulator/device matrix
1. At default, largest accessibility text and 320pt-like compact content width, light/dark, Increase Contrast, Reduce Motion/Transparency and RTL: all labels/amounts/options readable; controls44pt; no gesture-only deletion; keyboard dismissal; VoiceOver order and choice clarity.
2. Camera unavailable, denied, restricted and subsequently enabled: explanatory error plus selected-file alternative; no contacts/mic/location requests. Selected-photo provider cancel/offline/cloud-only timeout: pending failure and explicit cancel/retry, never fake success.
3. Still JPEG/PNG/HEIC, all orientations, maximums and rejection cases on a real device; six-photo memory usage; metadata inspector confirms no private EXIF/GPS/IPTC/XMP in share copies. Camera fallback explicitly treated as generated imported source.
4. Kill/relaunch before/after every journal boundary and DB save; valid referenced files preserved, incomplete selection actionable. Force failed/full storage at staging/rename/metadata commit/journal cleanup. Unlock after complete file protection denies reads. No silent reset or weaker protection.
5. Version1 note + changed price/caption/order produces version2 without transferring the note. Export each retained version; compare exact amounts/text/photo order. Cancel share, fail destination, return: no sent/read/approved claim.
6. Long baseline4,000/additions2,000/exclusions2,000, emoji, combining/ZWJ glyphs, Arabic/Hebrew and long unbroken strings: PDF paginates with no missing text/images. Verify actual PDF readability and text order in a viewer; test page limit is explicit, not truncation.
7. Delete/cancel one job then all data, relaunch and inspect app storage: correct targeting, no remaining job media/exports. Inject cleanup failure: retained tombstone plus visible recovery. Previously shared copies unaffected.
8. Backup/restore with supported device workflow: document actual behavior, no data-survival/privacy guarantee until observed. JSON export is never called a restore feature.
9. Device locked/background/foreground/provider callback races: no stale import commits, hung navigation or privacy leaks. Test system termination under memory/storage pressure.

## Release gates separate from Stage A source
No App Store/TestFlight distribution, developer account, signing, entitlement authorization, support route/privacy publication or paid external testing has been performed. Stage B, billing/deployment and real customer-data pilot require their own authorization and validation. Proposed economics are not validated by test success.
