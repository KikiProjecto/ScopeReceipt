# Focused research: one iOS project, ScopeReceipt

**As of December 23, 2026, Asia/Jakarta. Decision: authorize only a bounded experiment after design approval; no validated profitable-business claim.**

## Executive decision

Continue one project: an **Arrival Scope Receipt** for a solo deep-/move-out cleaner, using **ScopeReceipt** as an uncleared working name. The useful moment is arrival at a property where actual condition exceeds what was quoted and the customer is elsewhere. Preserve original scope, explicit alternatives, selected images and the customer's decision against the correct version.

The potential advantage is **less setup and faster safe execution without CRM migration**, not a novel feature combination. This is a weakly defended product hypothesis until an adequate substitute loses a fair comparison and customers repeatedly pay. Do not describe it as undiscovered whitespace.

The [full proposed design](/home/kiki/appleDev/IOS/ScopeReceipt/docs/superpowers/specs/2026-12-23-scopereceipt-design.md) chooses a local native slice followed by a separately gated minimal remote approval service. No application scaffold exists yet.

## What is inherited, and what was newly checked

The completed original study contains ten researcher reports and source ledgers. It compared many categories; its final decision was validation-first rather than production commitment. That research is preserved at [the original final report](/home/kiki/Developments/appleDev/research/ios-opportunities-2026-12-23/deliverables/deep-research-ios-app-opportunities-2026-12-23.md) and [all ten reports](/home/kiki/Developments/appleDev/research/ios-opportunities-2026-12-23/deliverables/all-10-research-reports.md).

This follow-up is **not another three-hour run** or a new ten-worker market scan. It audits the selected job, decisive competitors, native feasibility, operating states and validation economics. Fifteen canonical primary sources are in [the new ledger](/home/kiki/appleDev/IOS/ScopeReceipt/docs/research/sources.json); do not add that count to the old study as if all URLs were new or independent. No interviews, observation of field jobs, hands-on competitor tests or paid demand were collected.

## 1. The evidence supports a workflow, not a business

The eMaids agreement describes assessment photos and changed scope/rates; it also treats those photos as confidential. This supports investigating the problem and taking privacy seriously, not uploading another operator's photos or claiming that a web signature is necessary. [SR04]

A Nashville operator distinguishes normal-condition scope from extras and approved condition-based charges. Its marketing is a concrete workflow example, not a measured distribution of exception frequency or customer loss. [SR05]

**Unresolved questions that matter:** How many suitable solo operators encounter this often enough? How much active time does a correct current process take? What do customers actually understand and approve? Do operators need a second tool? Can any reachable channel supply retained customers at an affordable total cost?

No occupation-count-to-TAM multiplication, assumed iPhone penetration, fabricated search volume, app downloads, competitor revenue or willingness-to-pay figure is used.

## 2. Closest substitutes are strong

All prices below are **advertised USD monthly offers checked December 23, 2026**, not quotations, actual purchases or evidence of our price ceiling. Details and qualifications are in SR01–SR03.

| Substitute | Current evidence | Implication |
|---|---|---|
| ServiceM8 | Free: one user, 30 new jobs/month. Pricing-grid HTML checks photos, quote options, online acceptance and remote signatures in all five plan columns. | A new standalone product must beat a capable free alternative; those functions are not a moat. |
| Maidily | Free: 10 jobs/month; Start: $29 for 50 jobs; Grow: $49 for 150 jobs. Specialty page explicitly describes arrival photos and revised quotes for approval. | Direct workflow overlap. Exact revised-scope feature tier remains unverified; do not assume every marketed feature is free. |
| Operator's own photos/text/quote | No vendor charge modeled; actual tools, labor, clarity and history must be observed with permission. | Often the strongest switching baseline. “Free” does not make operator time zero, but it can still be entirely adequate. |

**December 26 public-page spot check via Obscura:** ServiceM8 still lists Free at $0, one user and 30 jobs/month; its pricing page describes quoting/invoicing and job photo history across plans, with online quote options and acceptance in the feature grid. Maidily currently lists a free tier capped at 10 jobs/month, Start at $29 for 50, Grow at $49 for 150, and Scale at $99 for 250; its specialty pages market revised quote approval, arrival-condition documentation, photos and checklists. These are vendor-published offers and feature claims, not account tests. They reinforce that a separate app must prove a faster, safer fit for solo operators already using adequate tools. No pricing assumption or differentiation claim is upgraded from this page review.

For ServiceM8, the [additional origin-HTML grid audit](/home/kiki/appleDev/IOS/ScopeReceipt/evidence/servicem8-feature-audit.json) resolves the flattened-table ambiguity without claiming a functional test. No competitor account or checkout was opened. Maidily's exact mid-job-approval quality and entitlements remain untested.

Do not launch on “cheaper CRM,” “AI quotes,” “offline photos,” “export” or “no customer install” as unique differentiators. The original field-service report already established adjacent overlapping products; this phase did not rescan them to inflate source count.

## 3. The narrow candidate, with explicit exclusions

**Buyer:** a sole owner who does residential deep-/move-out jobs, already has a booking/quoting method, and can show a recent real arrival exception. Not a hotel housekeeper, a crew dispatcher or a buyer needing a CRM replacement.

**Job:** document the unexpected condition; choose explicit additional price/time or original-scope exclusions; share only relevant information; preserve the response with the exact version. A proposed paired speed target is ≤90 seconds active preparation and at least twice as fast as an adequate safe baseline. It is not an observed speed or a promise that a remote customer replies in 90 seconds.

**Unvalidated price:** $19/month, not automatically annual billing. Subscription suitability itself is uncertain if exceptions are episodic. If a template or a one-time export solves it, stop the subscription thesis.

**Excluded:** routes, invoices, cleaning payment collection, AI estimating, tracking, payroll, CRM integrations and multi-seat administration. Those would change the business and cannot be added to rescue poor pilot results.

## 4. Native feasibility and the local constraint

Primary Apple documentation supports the proposed building blocks: SwiftData persistence, selected-media loading and local PDF generation. It also exposes two relevant traps: an iCloud photo placeholder may not load offline, and user force-quit cancels background transfers. These motivate durable import state and honest pending labels rather than background-sync promises. [SR06–SR10]

The recommendation is native SwiftUI/SwiftData, with an assistant-proposed iOS 18 minimum and Swift 6 language mode. It is not a claim about current device market share. The local machine is Linux and lacks `swift` and `xcodebuild` on PATH; no native build/test is claimed. A compatible Mac/Xcode setup is a real verification dependency, not something `xcodegen` alone supplies. [SR11; local environment audit]

Stage A is local-only and cannot verify remote decisions. Stage B must attach responses to immutable versions and handle stale links, revision/approval races and deletion. These are planned requirements, not currently implemented features.

## 5. Policy and validation traps

Software unlocks and a cleaner's physical-service invoice are different commercial transactions. Model platform fees conditionally; do not claim a blanket physical-service or B2B exemption for the subscription. Account creation would also trigger an in-app account-deletion requirement. [SR12–SR14]

A materially important correction to a naive pilot: TestFlight and StoreKit sandbox transactions do not charge actual money. They are technical tests, not proof that eight people paid $19. A separately authorized compliant release is needed to count real software payment. A paid concierge exercise could test service value, but would not establish app conversion or software retention. [SR15]

## 6. Economics reject optimism under the inherited assumptions

The [reproducible model](/home/kiki/appleDev/IOS/ScopeReceipt/research-models/economics.py) rechecks four inherited scenarios and adds a stricter six-month cohort gate. The hypothetical base remains negative after valued founder time. These are scenarios, not invoices, forecasts, tax advice or actual charges. See [economics interpretation](/home/kiki/appleDev/IOS/ScopeReceipt/docs/research/economics.md).

Coding faster does not fix unknown channel access, onboarding, support and retention. Do not improve the model by assuming free organic acquisition, zero founder labor, unlimited free hosting or a future price increase without evidence.

## 7. Contrarian case and what would change the decision

**Best argument against building:** a safe text/photo workflow or existing free CRM may already do the whole job. A second private-photo system adds duplicate entry, another link the customer may distrust, and operating liability. The exception may occur too rarely for a subscription. The current model's acquisition cost is too high for the six-month recovery criterion.

**What could change that:** actual artifacts establish repeated exceptions; a correct native flow beats the best adequate baseline; customers understand the alternatives; users pay and keep using it; and acquisition plus initial service/support fits a measured recovery budget. A larger market-size slide, more competitor feature lists or a popular AI label would not change that decision.

**Immediate next decision:** approve the bounded Stage A design, change it, or stop. No commercial expansion is recommended from desk research alone.

## 8. Methods, limits and rerun inputs

- Primary-page extraction through Exa, a limited Tavily fallback, and read-only direct origin HTTP/content-marker checks. All 15 canonical origin requests returned HTTP 200; some API pages are JavaScript shells, so HTTP success alone is not semantic verification. Body fingerprints/marker limits are in the ledger.
- Firecrawl CLI and key were unavailable; Firecrawl was **not executed**. Context7 returned monthly quota exceeded. `web.run` returned no usable source text in this continuation; no citations are invented for those empty results.
- The first PDF API path was mistyped; only the corrected, substantively retrieved `UIGraphicsPDFRenderer` page is used. No bypass, authentication or paid setup was attempted.
- Facts, vendor claims, design choices and economic assumptions are distinguished. Public offers are not verified execution; operator terms are not representative demand.
- One bounded independent builder check reviewed the design only; it did not repeat market research or implement product code. Original ten workers were not restarted.
- Actual provider token/billing events were not exposed. No token total or monetary charge is reported. Business cost assumptions are labeled models.
- Rerun scope: selected arrival-scope job only; US/USD; primary competitor offers and Apple docs; no new sector scan, no external accounts/outreach, no timed multi-hour run.

## References

IDs resolve to [the human-readable source index](/home/kiki/appleDev/IOS/ScopeReceipt/docs/research/sources.md) and [structured claims/limitations](/home/kiki/appleDev/IOS/ScopeReceipt/docs/research/sources.json). Publication dates are left null where not established; access date is not a publication date.
