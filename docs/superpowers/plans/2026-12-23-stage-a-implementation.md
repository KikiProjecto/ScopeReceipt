# ScopeReceipt Stage A Implementation Plan

> **For agentic workers:** Use executing-plans for parent-owned tasks; bounded media/export implementation workers share only the interface contract. Checkboxes record actual progress, not release claims.

**Goal:** Build the approved local iPhone capture → scope alternatives → immutable version → outside-reply note → PDF/JSON workflow.

**Architecture:** Foundation-only value types and file lifecycle in a local Swift package. SwiftData persists a schema-versioned aggregate per job behind explicit transactions; immutable versions retain their own media captions/order. SwiftUI uses local editing buffers and explicit consequential saves. Apple media and PDF adapters do not own pricing or approval truth.

**Tech Stack:** Swift 6 language mode, SwiftUI, SwiftData, PhotosUI/CoreTransferable, ImageIO, UIKit PDF/camera, Swift Testing and XCTest UI tests. iOS 18 minimum. XcodeGen configuration; no third-party runtime dependencies.

**Spec:** /home/kiki/appleDev/IOS/ScopeReceipt/docs/superpowers/specs/2026-12-23-scopereceipt-design.md (user approved Stage A after document was written).

## Global Constraints
- Destination /home/kiki/appleDev/IOS/ScopeReceipt only; preserve Afterkeep and research artifacts.
- USD integer cents; nonnegative inputs; checked revised total ≤ USD100,000. Additional duration 0–1,440 integer minutes.
- Baseline 4,000; additions/exclusions 2,000 each; caption500; reference80 Unicode characters. Bound exception to4,000, customer display name160, reply note4,000 as explicit builder choices.
- Six photos/version; 20MiB source; 40MP; JPEG/PNG/HEIC still images only, no RAW/video/Live Photo motion.
- Selected bytes must be durable before freeze. Journal file/DB boundary; never reset a failing store automatically.
- Every decision-relevant edit creates a new immutable version. Operator notes never claim verified customer approval, delivery or legal proof.
- No backend, remote link, account, billing, cloud sync, analytics, deployment, purchases or outreach.
- Use native accessible controls, Dynamic Type, system typography, one quiet accent and semantic states. No gesture-only destructive control.
- Linux Swift tests are not native iOS build/device evidence. No linked Mac is available.

## Review Focus
1. Interrupted import at file/metadata boundary: reconciliation preserves references and reports incomplete selection (Tasks2/3).
2. Unicode and long unbroken strings: validation counts graphemes; PDF pagination must make forward progress (Tasks1/4).
3. Save/delete failure: previous committed aggregate and referenced media survive (Tasks2/3).
4. Stale sheet/job or note against old version: explicit IDs, current job review and no decision transfer (Tasks1/5).
5. Async import while navigating/deleting: durable pending state, serialized mutation, no freeze of partial images (Tasks2/5).

## File ownership and integration
- Parent: Package.swift, Sources/, Tests/, App/Persistence/, App/Features/, App/Design/, app entry/config, scripts and docs.
- Media worker: App/Media/ and NativeTests/MediaTests.swift only.
- Export worker: App/Export/ and NativeTests/ReceiptPDFTests.swift only.
- Interfaces: docs/engineering/interfaces.md. Workers must not modify another owner's paths or launch descendants.

### Task1: Checked domain and immutable receipts
- [ ] Write failing MoneyTests and ScopeTests for exact amounts, invalid input, overflow, text limits, missing media, versions and explicit note provenance.
- [ ] Implement Money, ScopeDraft, ScopeVersion, JobRecord, MediaAsset, ExternalReplyNote and schema-versioned ReceiptExport; no mutable snapshot fields.
- [ ] Run `swift test`; require actual green Swift compilation/tests before integration. Commit only this new repository if Git is initialized; never modify another repository.

### Task2: File durability and recovery
- [ ] Write failing MediaFileStoreTests for pending journal, partial/final files, safe paths, failed cleanup and job deletion.
- [ ] Implement begin/commit/reconcile/remove lifecycle with protected atomic writes on Apple; enforce UUID-owned paths; retain prepared orphan files until reconciled.
- [ ] Run `swift test`; validate relaunch against real temporary directories. DB-save failure cleanup is retryable, never silently presented as success.

### Task3: SwiftData and application shell
- [ ] Write native persistence tests for save/reload, immutability, transaction rollback and delete targeting; mark NOT RUN on Linux.
- [ ] Implement StoredJob and JobStore with schema-aware decoding, explicit save/rollback and no auto-reset; cloudKitDatabase.none and complete data protection. Use pending imports in committed aggregate.
- [ ] Generate Xcode project and inspect build membership/settings; parse Apple-only Swift as syntax-only, clearly distinct from typechecking.

### Task4: Media and paginated export
- [ ] Media worker writes Apple image tests first (size/type/orientation/metadata/missing input); implements file Transferable, bounded ImageIO processing and camera UI.
- [ ] Export worker writes native PDF tests first (multi-page long/Unicode, missing images and provenance); implements export coordinator, PDF and share sheet.
- [ ] Parent integrates with exact contract and runs portable export JSON tests; native tests remain unverified until Mac execution.

### Task5: Complete native workflows
- [ ] Write UI test scenarios before views: create, edit, review/freeze, external-note provenance, version history, export and delete/cancel.
- [ ] Implement Jobs, job editor, ordered selected-photo management, review, version detail, reply sheet and help/privacy/recovery. Make pending/failed media actionable; save errors keep local text.
- [ ] Validate no network/paid SDK, bounded text, target sizes and navigation return paths by source checks; do not call this runtime accessibility verification.

### Task6: Verification and durable handback
- [ ] Run full package suite, release build, configuration/JSON/plist checks, source syntax check and original economic checks.
- [ ] Fresh independent review of whole source; fix material findings with regression tests where executable.
- [ ] Update acceptance matrix with real evidence vs NOT RUN; README with exact Mac commands and no release guarantee.
- [ ] Preserve planning-stage evidence, add implementation evidence, recheck all113 Afterkeep fingerprints.
- [ ] Preview/render a clearly labeled implementation overview; never pass an HTML specimen off as an iOS screenshot.

## Self-review and execution ruling
All Stage A spec sections map to Tasks1–6; Stage B intentionally excluded. Interfaces are frozen before worker dispatch. User explicitly directed continuous work through completion, so execution proceeds without another design/plan approval pause. A native SDK/build or device-only failure remains a release gate, not something a static review can waive.
