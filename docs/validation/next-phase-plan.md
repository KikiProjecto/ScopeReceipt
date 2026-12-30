# Next-phase gates and commercial validation plan

**Status: planning only; not an authorization.** Stage A native source is implemented and portable/static checks pass on the Linux host. Native iOS verification and all external/commercial gates are **NOT RUN**. This plan lists prerequisites, evidence and stop conditions for G2–G6 from [the approved design](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/superpowers/specs/2026-12-23-scopereceipt-design.md). It promises no dates or delivery times and creates no new demand evidence. Recruitment, deployment, accounts, external services, real customer data, spending and paid release each require separate approval.

Gate detail, sample definitions, experiment log fields and stop conditions live in the [validation protocol](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/validation-protocol.md). Current pass/fail status is in the [acceptance matrix](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/acceptance-matrix.md) and [implementation verification](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/implementation-verification.json).

| Gate | Current status | Exit evidence |
|---|---|---|
| G0 design | Approved for bounded Stage A only | Historical spec; approval did not authorize Stage B, real data, outreach, spending or billing |
| G1 domain | Portable tests pass; native persistence NOT RUN | 56 portable Swift tests in 8 suites; native SwiftData tests authored, NOT RUN |
| G2 local slice | **NOT RUN** | Native build/test logs, device/simulator QA and accessibility evidence under `evidence/native/` |
| G3 workflow | **NOT STARTED** | Approved paired synthetic workflow sessions and decision log |
| G4 remote pilot | **NOT IMPLEMENTED / NOT RUN** | Passing remote acceptance matrix, security/privacy review, approved provider/budget/deployment and device network QA |
| G5 billing/limited release | **NOT IMPLEMENTED / NOT RUN** | Separately approved compliant real-billing release and verified real payments/renewals |
| G6 expansion | **NOT MET** | Observed cohort contribution payback ≤6 months plus further 90-day retention observation |

## G2 — Native local slice

Run on a Mac with Xcode, an installed iOS 18+ simulator or device, and XcodeGen, following the [native QA runbook](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/native-qa-runbook.md).

- Record Mac hardware, macOS, `xcodebuild -version`, `swift --version`, XcodeGen version, SDK/simulator/device versions, source fingerprints and exact commands under `evidence/native/`.
- Run `xcrun simctl list devices available`, choose an actual installed destination, then `DESTINATION='platform=iOS Simulator,id=…' ./scripts/verify-ios.sh`. Save the `.xcresult` and logs.
- Fix all native typecheck, availability and Swift 6 concurrency failures before any runtime pass claim.
- Execute the authored native suites: JobStore explicit save/reload, immutable versions and outside notes, invalid-update preservation, targeted deletion; stale canceled provider completion and whole-data deletion/cleanup; read-only DB write rejection; media encodings/orientations/limits/metadata removal/camera cancellation; PDF long Unicode pagination, selected photos, missing-media failure, JSON/provenance and protected exports.
- Execute the nine authored UI scenarios and the manual matrix in the runbook: Dynamic Type at largest accessibility size, narrow-width layout, light/dark, Increase Contrast, Reduce Motion/Transparency, RTL, VoiceOver order and 44pt controls; camera denied/unavailable fallback; still-photo format/limit/metadata checks; kill/relaunch and injected storage/write failures; version-one-note plus changed-price/caption/order producing version two; long Unicode/RTL PDF pagination; job deletion and injected cleanup failure; backup/restore; locked/background/provider-callback races.
- The Dec 28 defect fixes (duplicate pending-start rejection, stricter structural integrity validation, persisted non-fatal export-cleanup failure messaging, six-photo recovery distinction, ready-journal staged-file recovery and symlink rejection in export paths) must be covered by the native runs where applicable. The symlink export regression is authored in `NativeTests/ReceiptPDFTests.swift` but NOT RUN. Portable checks do not satisfy this gate.

Stop if any native build, persistence, recovery, export or accessibility check fails. Passing G2 establishes the local slice only; release readiness and Stage B remain separate.

## G3 — Paired synthetic workflow

Requires separate approval for recruiting, consent, recording and any incentive. No contact with businesses or collection of client data is authorized by this plan.

- Recruit 20 consenting owner-operators doing residential deep/move-out work who can show a relevant recent exception and describe their current quote/communication process. Ask for a redacted artifact from the last 30 days and establish whether enough upcoming exceptions exist to test three real jobs. Exclude buyers already satisfied with the same workflow or requiring team/CRM migration; record exclusions rather than substituting friends.
- Use the [scope change comparison worksheet](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/scope-change-comparison-worksheet.md) with equivalent synthetic cases and known required fields. Counterbalance order. Do not coach either method or copy unnecessary client data.
- Measure active operator preparation time separately from technical/network wall time, setup time, customer-response elapsed time and safety/completeness. Report medians and every individual result, retaining failures.
- Pass requires ≤90 seconds active preparation and at least 2× improvement over the operator's strongest adequate baseline, with no safety/critical regression. Any critical misassociation, implied consent, hidden/edited original-scope option, false delivery/identity/durability claim or lost content marks the case failed regardless of speed.
- Stop if existing tools are adequate and the concept is not faster, is confusing, or needs extra steps/coaching. Do not broaden scope to rescue the result. This gate does not establish willingness to pay, retention, legal effect or market size.

## G4 — Stage B remote pilot prerequisites

Before any real client data or deployment, Stage B must be specified and built against the [design service contract](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/superpowers/specs/2026-12-23-scopereceipt-design.md), and the following must be implemented and tested. Provider selection, current library documentation, security review, budget and deployment permission are separate approvals; none has been requested or granted here.

- **Owner access and links:** authenticated owner sessions; customer URLs are bearer access links restricted to one version; default validity 48 hours, maximum seven days, with visible absolute expiry including timezone; revocation and supersession; links never expose other jobs or versions.
- **Transactional decisions:** server checks owner/job/version relationships, active version, expiry and revocation in the same transaction as recording the decision. At most one live decision per version. Stable operation IDs and safe retries; identical retries return the original result and conflicting retries never overwrite it. Expiry uses server time; device timestamps remain labelled device-reported.
- **Race and failure behavior:** transactional publish/decision/revoke races; supersession atomically supersedes the previous live version and activates the replacement; an earlier acceptance committed before supersession is preserved and surfaced, never transferred to the new version. A superseded link cannot accept and does not redirect to newer private content. While a revision is unpublished, warn that the previous version may still receive a decision. Pending offline revocation is a request, not completed revocation. Network timeouts show unknown/pending, never optimistic acceptance; retry retrieves the same result. Offline UI never implies current server status.
- **Transport and abuse controls:** HTTPS; disable caching, indexing and referrer leakage; redact tokens from logs and analytics; protect decision submissions against cross-site misuse; rate/abuse limits; published support and content-reporting route.
- **Privacy and deletion:** purge cloud derivatives, snapshots and decision records 30 days after final decision or link expiry, with warning and export before purge; links become unavailable immediately on expiry or revocation. Confirm the chosen provider's actual backup and deletion behavior. Job deletion disables access immediately, purges active storage within seven days and provider backups within 30 days. Account deletion is initiable inside the app. Publish a privacy/retention notice matching tested behavior. These are design targets, not implemented guarantees or legal advice.
- **Network and scope:** foreground publish/retry/state refresh and last-retrieved time; background transfers are not a launch promise. No notifications are required for correctness. Real-device network QA covers timeout, retry, duplicate submission, offline edit/revoke race, revocation and expiry.
- **Exit evidence:** all Stage B remote acceptance cases pass on the chosen provider; security/privacy review; provider deletion/backup confirmation; support route live; approved operating budget and deployment permission; real-device QA logs. Pause external testing immediately on any misassociation, unauthorized disclosure or false approval.

## G5 — Real payment and limited release

Only after G4 and separate approval for a compliant limited real-billing release, developer account, signing, privacy/support publication and any storefront distribution.

- No TestFlight, StoreKit sandbox, comped, refunded or otherwise test purchase counts as payment evidence.
- Proposed threshold: of the 20 qualified active testers, at least 8 make a real, non-refunded $19/month software payment, use the workflow on at least three real jobs, and renew into month two.
- Record real payment environment, amount, refunds and renewal status. Sandbox tests verify billing behavior only. A paid concierge exercise, if separately permitted earlier, is service-value evidence, not app revenue or retention.
- If the threshold passes, follow a further 90 days before assuming durable retention or pushing annual plans. TestFlight/sandbox results must not be described as actual payments.

## G6 — Observed cohort payback and expansion

Do not claim expansion unless observed cohort contribution shows payback within six months. Use observed payments, refunds, support time and attributable acquisition effort/cash, not industry CPI, gross revenue or a no-churn extrapolation.

Current offline arithmetic in the [economics model](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/research/economics.md) (assumptions unvalidated; **not observed CAC/LTV**):

| Check | Result |
|---|---:|
| Base gross billings (year) | $11,999.82 |
| Recurring cash before founder labor | $6,344.39 |
| After recurring valued founder labor | −$16,495.03 |
| Also after startup allowance | −$29,495.03 |
| 30% platform-fee sensitivity: before labor / after labor / after startup | $4,598.42 / −$18,241.00 / −$31,241.00 |
| Support-adjusted contribution per paid month before fixed cost | $8.4155 (~$8.42) |
| Modeled loaded marketing acquisition per start ($150 + 12h × $50)/10 | $75.00 |
| Initial cohort cost per start (onboarding $12.50 + allocated trial intake $6.25 + trial service $0.50) | $94.25 |
| Expected six-month contribution per start before fixed cost | $43.50 |
| Marketing-only ceiling under other assumptions | ~$24.25 |
| First modeled payback month | 19 |
| Six-month payback gate | **False** |

The $150 cash plus 10 founder hours at $50/hour recruitment allowance equals $81.25 per retained buyer at eight retained buyers; it is a proposed planning cap, not spending permission. Track failed contacts, community permissions, setup, trial intake, refunds and onboarding. Community/directory presence is not free channel access. Passing the six-month gate still excludes fixed overhead, taxes, FX, devices, insurance, unusual legal/security incidents and extra support, and does not prove whole-business profitability. Service costs must not be double-added to the annual model.

## Stop conditions (apply at every gate)

Stop or pause the affected external work if any material condition persists:

- Existing tools are adequate, the native flow does not safely save substantial time, or duplicate entry remains necessary.
- Exceptions are too infrequent for repeat use or users want only a one-time template.
- Customers distrust or refuse the link, or the actual decision keeps happening elsewhere with no service value.
- Any customer/job/version misassociation, unauthorized disclosure or false approval appears; pause external testing immediately for a critical defect.
- Paid and repeated use, month-two renewal or observed acquisition recovery misses the threshold.
- The pilot requires scheduling, billing, deep integrations or more complex legal/security promises to work.

Failure must not automatically add CRM, invoicing, AI or other scope. Record a dated proceed/revise/stop rationale and retain negative results.

## Experiment log fields

Use pseudonymous participant/job IDs: consent scope and date; qualification or exclusion reason; baseline tool; method order and case; setup minutes; active seconds; wall seconds; completion and safety outcome; number of real jobs; decision provenance; support minutes; actual payment environment, amount, refund and renewal status; attributable acquisition effort and cash; dated proceed/stop rationale. Avoid unnecessary client content in analytics. This schema is a plan; no events have been recorded.

## Unresolved approvals and unknowns

- Mac/Xcode/native simulator/device access and any Apple developer account or signing.
- Separate permission for recruiting, incentives, consent, recording and synthetic/redacted case handling.
- Stage B design choices: provider, operating budget, security review, privacy notice, support/abuse route, domain/accounts and deployment.
- Separate permission for real customer data, real billing, limited release and any storefront distribution.
- Real demand, willingness to pay, churn, support burden, acquisition cost, provider costs and observed payback are all unmeasured.
