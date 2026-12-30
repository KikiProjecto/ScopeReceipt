# Acceptance matrix — Stage A implementation / verification limits

**Updated December 28, 2026:** Stage A source implemented; the portable suite passes with 56 tests in 8 suites. Native tests are authored but NOT RUN. XcodeGen generation and Swift frontend parsing are not native typechecking or runtime evidence. Gate prerequisites and unresolved approvals are tracked in the [next-phase plan](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/next-phase-plan.md).

| ID | Case | Evidence / status |
|---|---|---|
| A01 | Invalid/non-USD/negative/overflow amounts | **PASS portable** MoneyTests; native text-input QA NOT RUN |
| A02 | Exact integer-cent quoted sum | **PASS portable** exactCheckedSum / version tests |
| A03 | Edit scope/price/caption/order/media → new snapshot | **PASS portable** snapshotDoesNotChangeAndNotesStayOnOriginalVersion / captionOrderAndMediaAreFrozen; native store/UI NOT RUN |
| A04 | Operator outside reply exact-version provenance | **PASS portable** notesRequireExistingVersionAndChoiceIsExplicit / JSON; native UI/PDF NOT RUN |
| A05 | Offline cloud-only photo cannot fake durability | Pending state/cancel implemented; **NOT RUN device** |
| A06 | Import boundary crash/relaunch | **PASS portable** journal prepare/recover/finish, failed/partial files, stale/canceled session; **NOT RUN native** SwiftData + termination/fault matrix |
| A07 | Disk full / locked file / DB save failure | Explicit rollback/no-reset/retry implemented; read-only DB test authored. **NOT RUN native/device** |
| A08 | Wrong/unsupported/large image, bounded memory | **PASS portable** source byte and asset dimension validation; **NOT RUN native** ImageIO/HEIC/orientation/metadata/memory tests |
| A09 | Missing selected derivative → no omitted-photo export | **PASS portable** missing durability blocks freeze; native export preflight/tests authored, **NOT RUN native** |
| A10 | Long Unicode/emoji/RTL/Dynamic Type UI/PDF | **PASS portable** grapheme bounds; native pagination/accessibility tests authored, **NOT RUN native/manual** |
| A11 | Camera denied/unavailable + alternative | Native adapter implemented/tests authored; **NOT RUN device/simulator** |
| A12 | Share cancel/failure leaves records/no delivery claim | Adapter completion has no model-state mutation; **NOT RUN native/manual** |
| A13 | Confirm/delete/cancel, file retention/relaunch | **PASS portable** safe file targeting and referenced-asset protection; native tombstones/tests authored, **NOT RUN native/manual** |
| A14 | Future entitlement loss doesn't block read/export | No entitlement/paywall exists in Stage A. Future integration gate only |
| A15 | Backup/restore and OS complete data protection | Entitlement/directory/file settings **static checked**; **NOT RUN device/restore** |
| A16 | Duplicate preparation start for the same pending import | **PASS portable** ImportActivityTests duplicateStartForSamePendingIsRejectedWhilePreparing; native provider timing NOT RUN |
| A17 | Corrupt job graph: non-finite dates, pending start time, duplicate IDs, pending/media ID overlap, overlong pending failure text | **PASS portable** IntegrityRegressionTests structural validation rejects these; native store open/save NOT RUN |
| A18 | Launch export-cleanup failure and six-photo pending recovery messaging | Implemented in JobStore source: cleanup failure is non-fatal and persisted across `reconcile()`, and recovery distinguishes a recovered durable asset from an unavailable import. Native SwiftData behavior **NOT RUN** |
| A19 | Ready journal left before the final staging rename | **PASS portable** MediaFileStoreTests readyJournalRecoversUnmovedStaging and readyJournalDoesNotPublishIncompleteOrSymlinkedStaging; recovery publishes only complete, symlink-free staged files and is idempotent. **NOT RUN device** power-loss matrix |
| A20 | Symlinked export roots, job directories, publication parents or destinations | Hardened ExportCoordinator/ProtectedExportFile reject existing and dangling symlinks before creating directories and never replace an existing destination. Native ReceiptPDFTests symlinkedExportPathsAreRejected is authored; **NOT RUN native** |

## Stage B — deliberately not implemented
B01–B15 from the approved spec (transactional publish/decision races, expiry/revocation/supersession, forwarded bearer links, authorization, cross-site protection, token leakage, account deletion, network reconciliation and billing) remain **NOT IMPLEMENTED / NOT RUN**. Operator notes are not substitutes for these gates. The [next-phase plan](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/next-phase-plan.md) lists the Stage B prerequisites and approvals required before any pilot.

## Evidence
- [Portable suite log](/home/kiki/appleDev/IOS/ScopeReceipt/evidence/build/swift-test.log)
- [Release library build](/home/kiki/appleDev/IOS/ScopeReceipt/evidence/build/swift-release.log)
- [Configuration and isolation checks](/home/kiki/appleDev/IOS/ScopeReceipt/evidence/build/configuration-checks.json)
- [Native QA runbook](/home/kiki/appleDev/IOS/ScopeReceipt/docs/validation/native-qa-runbook.md)
- [Next-phase gates and commercial validation plan](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/next-phase-plan.md)
- [Full approved spec](/home/kiki/appleDev/IOS/ScopeReceipt/docs/superpowers/specs/2026-12-23-scopereceipt-design.md)

No real interviews, jobs, payments or retention data. No test result establishes profitability, legal enforceability, identity or complete security.
