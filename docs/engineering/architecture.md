# Stage A architecture

User approved local implementation on December23,2026. The original spec is kept byte-for-byte so its independent design review remains attributable; its approval-pending status is historical.

## Boundaries

| Unit | Owns | Does not own |
|---|---|---|
| ScopeReceiptCore | Money/text/media bounds; immutable versions; notes; JSON envelope; import identity and file-journal lifecycle | SwiftUI, SwiftData or network |
| JobStore | Main-actor serialized structured metadata, explicit save/rollback, media import reconciliation, deletion tasks | Remote identity/approval or billing |
| Media adapters | File-based loading, still-image preflight, oriented stripped derivatives, camera permissions | Any claim of certified source or photo-based damage attribution |
| Export adapters | Selected derivative preflight, paginated PDF, JSON, image copies, share sheet | Delivery/read/decision state |
| SwiftUI features | Editing buffers, full review, exact-version navigation, recovery/help and destructive confirmation | Pricing/business rules only in views |

## Durable transitions
1. Commit a pending import to the job aggregate before receiving/loading provider bytes.
2. Create private journal/staging, bound/copy/validate source and produce a stripped derivative off the main actor.
3. Write ready-asset journal; move completed directory to final UUID path. Until both files can be read, freeze is blocked.
4. Commit MediaAsset + selection and remove pending metadata in one explicit DB save.
5. Clean journal only after metadata commit. Relaunch recovers ready files or leaves an explicit failed selection. It does not fabricate success.

Cancellation during provider loading clears only that import ID. A late load cannot clear or commit into a newer active import. Processing is serialized; deletion and freeze wait until it finishes.

Deletion commits job removal plus a DeletionTask in one metadata save; file cleanup runs after commit. A failure retains the tombstone for retry. Filesystem/SQLite atomicity is not assumed. Corrupt/newer-schema data stops opening without deleting the store.

The current implementation decodes all job aggregates on load; a corrupt one stops the store-opening workflow with a non-destructive error rather than hiding records. Large catalogs and schema migrations are not field-tested. Sources retained for historical versions are only erased by job deletion, never by deselecting a draft photo.

## Trust and export
ScopeVersion has immutable value fields. JobStore only accepts append-only history and media for an existing job. OutsideReplyNote uses explicit channel/choice and device time, not an `isApproved` Boolean. All output says operator-recorded/not independently verified; no choice is preselected.

JSON is Encodable only, schema1, includes data/path references but not source/image bytes. PDF and image export use only frozen selected derivatives. UUID-based per-job export directories allow deletion targeting. Cold start clears previous prepared exports; no share completion is treated as delivery or approval.

## Native constraints
Native code targets iOS18 / Swift6. No default-main-actor compiler setting was introduced; media processing is nonisolated, store/views/PDF rendering main actor. No third-party runtime dependencies or service credentials.

No linked Mac/Apple SDK was available. Native source parsing establishes grammar only. Xcode typechecking, ImageIO/CoreText/SwiftData runtime, device file protection, permission UX, photo-provider downloads, memory pressure, assistive technology and restore testing are still release gates.
