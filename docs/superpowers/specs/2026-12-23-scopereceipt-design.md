# ScopeReceipt — project design

**Status:** proposed design; awaiting user approval. No product scaffold or application code exists.
**Written:** December 23, 2026, Asia/Jakarta. **Name:** assistant-proposed working name; not trademark-cleared.
**Destination:** `/home/kiki/appleDev/IOS/ScopeReceipt/` — the literal `~/appleDev/IOS/<new project>/` requested by the user. This is deliberately separate from `/home/kiki/Developments/appleDev/IOS/Afterkeep/`.

## 1. Intent and why this one project

Help a solo residential deep-/move-out cleaner describe an unexpected arrival condition, offer a clear scope/price choice, and retain a readable record **before doing extra work**. The operator is the prospective payer; the customer must not need an app.

This is the single experiment selected from the completed ten-stream opportunity study, not a finding of an underserved or profitable market. The original recommendation was validation-first. The user's new instruction authorizes focused project work, not a declaration that commercial validation succeeded.

The proposed advantage is less setup and faster safe execution without migrating a business into another CRM. It is **not** a novel combination of photos, quotes and approval. See [focused research](/home/kiki/appleDev/IOS/ScopeReceipt/docs/research/research-brief.md) and [source ledger](/home/kiki/appleDev/IOS/ScopeReceipt/docs/research/sources.json), SR01–SR05.

### Goals
- Create a clear request from one real arrival exception, preserving baseline, additions, exclusions, price and selected images together.
- Recover local work after termination, failed photo imports and storage errors.
- Produce a useful PDF without cloud access or a continuing subscription.
- Eventually record a remote customer's explicit decision against the exact displayed version.
- Measure safe active preparation time and incremental recurring payment against adequate substitutes.

### Non-goals
Scheduling, routes, invoicing, collecting cleaning-service payments, payroll, CRM migration/integration, automated SMS, AI price estimates, continuous GPS, audio recording, teams, Android, web-based operator editing and app-generated legal contracts.

### Anti-goals
- Calling an operator's own entry a verified customer approval.
- Calling a selected photo durable before its bytes are safely imported.
- Starting extra work because a request was sent, viewed, queued or unanswered.
- Claiming legal enforceability, signer identity verification, tamper-proof records, damage attribution or guaranteed payment/dispute outcomes.
- Solving weak demand by expanding into a full CRM.

## 2. Approaches considered and proposed decision

| Approach | What it tests | Trade-off | Decision |
|---|---|---|---|
| Local capture/export only | Preparation speed, clarity, persistence and portability | Cannot validate live remote acceptance | Use as Stage A, not the complete commercial product |
| Native iOS + minimal no-install approval service | The full operator-to-remote-customer job | Requires server security, retention, owner authentication and operating support | Recommended end-state, gated behind Stage A evidence and separate deployment permission |
| Full cleaning CRM | Broad replacement of existing business software | Broad scope, migration burden and incumbent overlap | Reject |

**Assistant's technical proposal, not a decision attributed to the user:** Swift, SwiftUI, SwiftData and Apple media/PDF APIs; iPhone-first with an **iOS 18 minimum deployment target**. This is a compatibility/scope choice, not a claim that iOS 18 is current or has a particular market share. Use Swift 6 language mode, a compatible supported Xcode on a Mac, and no third-party runtime packages for Stage A.

The local host is Linux. Neither `swift` nor `xcodebuild` is on PATH. An `xcodegen` executable alone is not a native build environment. Native compilation, simulator execution, camera behavior and device testing remain unperformed. Apple tooling requirements are recorded as SR11; exact host/SDK versions will be pinned from a real Mac before claiming a build.

## 3. Authorization and release boundaries

### Stage A — bounded local experiment, proposed next build
Create local jobs, capture/import selected photos, compose two alternatives, freeze a version, export a PDF/JSON record and optionally **record an external reply reported by the operator**. No backend, login, network sync, payment screen, analytics SDK or customer website. Use synthetic data until explicit external-pilot permission.

A Stage A screen or export must say that external decisions are operator-recorded and not independently verified. It cannot satisfy the live remote-approval or real-payment gates.

### Stage B — remote service, separately gated
Only after the local workflow is correct and useful: authenticated owner service, private media storage, expiring/revocable no-install customer page, exact-version decisions, export/reconciliation and deletion. Before an external launch, settle hosting/provider choice, operating budget, owner authentication, support/abuse contact and retention implementation. These do not block Stage A and must not be silently provisioned.

No purchase, new account, domain registration, developer-account action, deployment, outreach, campaign or customer-data collection is currently authorized. Local implementation after design approval is not permission for these actions.

### Commercial expansion
TestFlight/StoreKit sandbox transactions are not actual payments (SR15). A willingness-to-pay interview or paid concierge exercise is not software retention. To count real software buyers, first obtain permission for a compliant limited release with real billing and required privacy/support controls. Only then apply the paid/repeat-use gates; do not route around platform rules to claim pre-validation.

## 4. Exact workflow and screen structure

Proposed information flow, not a finished visual design:

```text
Jobs
  New arrival request
    1. Job reference + customer display name
    2. Original scope + original quoted total
    3. Unexpected condition + selected photos
    4. Choice A: extra work / extra price / extra time
       Choice B: original scope / explicit exclusions
    5. Review exact text, totals, image recipients and version
    6A. Stage A: export request; record outside reply separately
    6B. Stage B: publish; share customer link; await server decision
  Version history / receipt export
Settings
  Export, delete local data, privacy/help
```

Use a short job reference and optional customer display name; street address, phone, email, lockbox and access codes are not required. No contacts permission. Avoid including unnecessary personal information in notes or images.

### Concrete synthetic example
Original quote **USD 220**; original scope excludes inside an oven. Arrival shows oven buildup. Operator offers **additional USD 45 / estimated 30 minutes**, revised quoted total **USD 265**, or original scope at **USD 220** with oven interior excluded. These numbers are fictional examples, not pricing advice, revenue evidence or tax calculations.

No default-selected customer choice. Stage B customer reads both alternatives and selected photos, then chooses “Approve additional work,” “Keep original scope with these exclusions,” or “Do not proceed / contact me.” Silence is not consent. A typed responder name is self-reported, not identity proof.

### UX requirements
Standard native navigation, labeled controls, large text support, VoiceOver order and useful empty/error states. No gesture-only destructive action, color-only state, full-screen marketing dashboard or forced account before local use. Review job/customer reference before every export and decision entry. Confirm deletion; make recovery actions explicit. Honor reduced motion. Exact styling remains a builder decision after correctness, not a new feature scope.

## 5. Data model and numerical rules

Use value types for domain rules and snapshots, with persistence behind a repository boundary. Do not put pricing or decision transitions only in views.

| Record | Required contents / purpose |
|---|---|
| Job | Stable local UUID; short reference; optional display name; created/updated device times; archived flag |
| ScopeDraft | Job UUID; mutable baseline, exception, additions/exclusions, USD integer-cent totals, minute estimates and ordered media references |
| ScopeVersion | UUID; increasing per-job version number; immutable copy of all displayed fields, ordered shared derivatives and creation provenance |
| MediaAsset | Job UUID; import/capture origin; app-managed source-file path; derivative path; load state; caption; device import time |
| ExternalReplyNote | ScopeVersion UUID; operator-entered choice, channel and note; device recorded-at time; explicit operator provenance |
| RemoteDecision (B only) | Server ID, ScopeVersion UUID, choice, self-reported name, server receipt time; no identity-verification flag |
| PublishReceipt (B only) | Server version ID, job/owner association, expiry, revocation/supersession state and server acknowledgement |

Money is **USD integer cents**; never binary floating-point money. Original total and additional amount are nonnegative. Revised total must equal their exact checked sum, within a proposed USD 100,000 maximum per request. Reject invalid/overflow input; no silent rounding, currency guessing, discount/tax engine or invoice. Show both original and revised quoted totals. Operator confirms any tax treatment in their own quote; this app does not calculate tax owed.

Estimated additional time is an integer from 0 to 1,440 minutes, labeled an estimate. Scope text limits: baseline 4,000 characters; extra-work description 2,000; exclusions 2,000; photo caption 500; job reference 80. Reject over-limit entries visibly, never silently truncate an exported/approved scope. These are proposed product bounds, adjustable after testing.

Editing any decision-relevant content, price, order/caption or selected image produces a **new immutable ScopeVersion**. Nothing previously recorded is rewritten. ExternalReplyNote and RemoteDecision are different types and labels, not one ambiguous Boolean called `isApproved`.

## 6. State invariants

Track three dimensions separately: **local durability**, **server publication**, **decision provenance**. A single status enum must not conflate them.

### Stage A
`editing → freezing → frozen local version → export prepared`

Importing assets can be `loading / failed / locally durable`. Freeze/export is blocked while a selected asset is missing, failed or uncommitted. Export completion is not proof of delivery or reading. An external reply note can reference a frozen version but cannot create a remote decision.

### Stage B
`unpublished → publishing → server acknowledged → awaiting decision → decided / expired / revoked / superseded`

- Publication succeeds only after required derivatives and snapshot are accepted by the server.
- Share no usable approval link before server acknowledgement.
- Browser response is authoritative only after a successful server write. Network timeout shows unknown/pending, never optimistic acceptance; retry retrieves the same result.
- Each publish/decision/revoke request has a stable operation identifier and safe retry semantics.
- At most one live decision per version; identical retries return the original result, conflicting retries do not overwrite it.
- Server checks owner/job/version relationships, active version, expiry and revocation in the **same transaction** as recording a decision.
- Expiry is evaluated by server time. Device capture/import timestamps remain labeled device-reported.
- Refresh displays when a server result was last retrieved. Offline UI does not imply current server status.

### Critical offline edit/revoke race
A local edit cannot revoke a live remote link. While a revision is unpublished, the previous version **may still receive a decision**. Display that warning. Publishing the replacement must atomically supersede the old live version and activate the new one. A pending offline revocation is a request, not completed revocation.

If an earlier version is accepted before supersession commits, preserve that earlier event and surface it during reconciliation; never transfer it to the new version. A superseded request page cannot accept; it asks the operator to send a current link rather than automatically redirecting the old bearer link to newer private content.

## 7. Local durability, media and export

SwiftData stores structured metadata; app-managed files store images. Their cross-store atomicity is **not assumed** (SR06). Stage A requires explicit saves at consequential steps and a recoverable import journal:

1. Copy selected bytes to a staging path owned by the app; report progress and errors.
2. Validate supported image decoding and size bounds, create a metadata-stripped share derivative, then move complete files to final paths.
3. Commit the MediaAsset reference only after files exist. Reconcile pending imports on next launch; incomplete files remain visibly pending/failed or are cleaned without deleting a referenced image.
4. Freeze a version only when every referenced selected derivative is durable; interrupted freezing leaves an editable recoverable draft, not a partially complete receipt.

Proposed initial bounds: six photos/version, 20 MiB/source image and 40 megapixels decoded; no video/RAW/Live Photo motion. Rejection must be visible and leave the draft intact. Use file-based loading/downsampling rather than materializing all photos at once. A picker placeholder can need an iCloud download (SR07/SR08); “offline capture” does not mean every existing library asset is available offline.

Keep imported source bytes separate from export derivatives and describe them as **imported source**, not certified camera originals. Do not write annotation changes into the source. Pixel markup/redaction tools are deferred; remove unsafe photos or import an already-redacted copy. Never send the entire job photo collection by default.

PDF generated locally with `UIGraphicsPDFRenderer` (SR09): job reference, version, baseline and both options, quoted totals, selected photos/captions, visible decision provenance, relevant times and limitations. Paginate long text; missing assets fail export rather than being omitted. Output plain readable text where possible. JSON schema-versioned export preserves structured snapshot data; it is not a promised restore/backup feature. Users can separately export selected image files. Keep read/export available regardless of a future paid entitlement.

Stage A has no ScopeReceipt cloud synchronization. Device backups may still include application data; do not promise that data can never leave a device. Document and test actual backup/file-protection behavior before release. Configure OS file protection explicitly; if protected files are unavailable while locked, wait and explain, rather than silently weakening protection. No custom encryption design is proposed.

## 8. Stage B service contract, not a deployed implementation

Logical components: authenticated owner API; transactional metadata store; private derivative object storage; same-origin customer approval page; bounded deletion job. Provider selection and current library docs are a separate pre-B decision. No public bucket, analytics pixels, third-party ad scripts or automatic contact imports.

Minimal operations:
- Owner publishes a complete immutable version with expected-current-version and stable operation ID.
- Owner gets publication/decision state and revokes an active version.
- Customer reads a single scoped version and submits an explicit choice.
- Owner exports/deletes a job and initiates account deletion.

Use established authentication/session libraries and standard secure link-generation facilities; do not invent cryptography. The customer URL is a **bearer access link**: anyone holding it may read/respond. Say this to the operator, restrict it to one version, redact tokens from logs and referrers, disable caching/indexing, enforce HTTPS, expiry/revocation and abuse limits, and protect response submissions against cross-site misuse. A forwarded link does not prove who responded. A published support/report-content route is mandatory before external use.

Proposed link validity: 48 hours by default, up to seven days, with a visible absolute expiry including timezone. Decisions are terminal for that version; correcting one requires an operator-issued new version. Revoking a link stops future reads/submissions, not erasure of downloaded copies or historical decision records.

Proposed retention before external deployment: local records until intentional deletion; cloud derivatives/snapshots/decision records purged 30 days after final decision or link expiry, with warning and export before purge. Customer links become unavailable on expiry even before purge. Owner job/account deletion first disables access, then purges active storage within seven days and documented provider backups within at most 30 days. **These are design targets, not implemented guarantees or statutory advice.** Final policy must match the chosen provider, deletion implementation and obligations before any customer data is uploaded. Account deletion must be initiable inside the app (SR14).

Start with foreground publish/retry and state refresh. Background transfers are a later optimization, not a Stage B launch promise; force-quit and scheduling caveats matter (SR10). No notifications are required for correctness. Poll/refresh on foreground and show last-known time; push can be evaluated later.

## 9. Validation and financial boundaries

The proposed USD 19/month software price is unvalidated. The inherited base model loses money after valued founder labor; no pricing, CAC, retention or cloud-cost assumption becomes a fact because an app is built. The [economic model](/home/kiki/appleDev/IOS/ScopeReceipt/research-models/economics.json) and [validation protocol](/home/kiki/appleDev/IOS/ScopeReceipt/docs/validation/validation-protocol.md) preserve assumptions and stricter cohort payback checks.

Candidate thresholds: 20 qualified operators; complete safe active preparation in ≤90 seconds and ≥2× faster than an adequate baseline; eventually 8/20 real paying users with ≥3 real jobs and month-two renewal; observed support-adjusted acquisition payback ≤6 months. Separate active preparation time from customer-response and network wall time. No external testing or spending has been performed. A paid gate can require a minimal compliant release; it does not authorize full production expansion in advance.

## 10. Proposed milestones, not an approved implementation plan

| Gate | Proposed work | Evidence required before proceeding |
|---|---|---|
| G0: design | Research/design/economics package | User approves this design or explicitly directs a different approach |
| G1: domain | Swift domain rules and persistence boundary; synthetic fixtures | Version/money/provenance tests pass on an actual Swift toolchain; no backend |
| G2: local slice | Native create → media → options → freeze → PDF/JSON | Native build, relaunch recovery, denied permissions, low storage, pagination and accessibility checks |
| G3: workflow | Permissioned substitute comparison | Material safe speed/clarity benefit; stop if adequate existing tools win |
| G4: remote pilot | Secure service/customer page and native reconciliation | Race/expiry/revocation/privacy/deletion tests, approved provider/budget/deployment and real-device network QA |
| G5: billing/limited release | Compliant purchase/restore/help/privacy, if approved | Real billing readiness; sandbox never counted as payment |
| G6: expansion | Only if observed metrics pass | Paid repeat use, month-two retention and ≤6-month measured payback; further 90-day retention observation |

No date or four-to-six-week delivery promise is made. The Mac/toolchain dependency, security review and external permissions are real gates. After approval, write an executable small-task implementation plan; do not mark milestones complete from this document.

## 11. Builder decisions and unresolved user approval

Builder may choose internal type names, test fixture organization, exact native view composition and PDF typography within these constraints. Stage A does not depend on backend vendor selection. No other business ideas, integrations or monetization features may be added without revisiting scope.

**Approval requested:** proceed with Stage A as the bounded first implementation, keeping Stage B as the specified but separately gated end-state. This approves the design, not purchases, deployment, outreach, real-data collection, guaranteed demand or release readiness.
