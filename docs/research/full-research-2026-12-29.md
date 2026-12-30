# ScopeReceipt — full product, business, marketing, system, engineering, and profit research

**Research date:** December 29, 2026 (US market; USD).  
**Scope:** continuation of the completed December 23 market study, not a new ten-workstream scan.  
**Disposition:** **continue only through controlled validation; do not treat this as a launch or profitability approval.**  
**Most urgent new finding:** the working name has exact-name public collisions. Pause external brand spend and complete naming clearance or rename before public marketing.

## Executive decision

ScopeReceipt is a bounded iOS tool for a solo residential deep-/move-out cleaner documenting an arrival condition that differs from the quoted scope. Stage A has local jobs, immutable quote versions, explicit “add work / keep original scope” alternatives, selected still photos, operator-recorded outside-reply notes, and local exports. The customer does **not** make a verified in-app decision in Stage A.

The evidence supports testing a **workflow hypothesis**, not asserting a market gap or a business:

1. A real job can create an awkward “what did we quote / what can the customer choose now?” moment.
2. ScopeReceipt’s most plausible wedge is lower preparation burden and better version-to-response association **without replacing a cleaner’s existing CRM**.
3. That wedge is not a feature moat. ServiceM8 advertises a free one-user/30-job tier and quote options/online acceptance across its plans; Maidily advertises a free tier and specialty-cleaning photo/quote workflows. Jobber also markets mobile quotes and client approval. Vendor claims are not hands-on tests.
4. The monthly subscription thesis is weak until actual exception frequency and repeat use are observed. The current $19/month scenario fails the model’s six-month CAC-payback gate and is negative after valued founder time at year one.
5. An exact-name web property called **ScopeReceipt** and a separate **ScopeReceipt MCP server** are publicly discoverable. The web property’s direct `/about` route currently reports “This app isn’t live yet,” while indexed pages describe a scope-creep/profit tool; this is a naming/search collision and an adjacent-category product, not proof of a functioning direct cleaning competitor. It still makes the name unsafe to assume clear.
6. The current iOS source remains unverified on native Apple tooling: the project reports 56 portable tests passing, but native typecheck, simulator/device, persistence, export, accessibility, and customer-link tests have not run. Stage B remote approvals, accounts, cloud storage, billing, deployment, and analytics are not implemented.

**Recommended next decision:** keep the project internal, freeze spending, and resolve naming; then complete native G2 verification on a Mac; then, only with separate recruitment/consent permission, run a paired synthetic workflow study. Do not build the remote approval service until the local workflow demonstrably beats the participant’s strongest adequate baseline.

## 1. Evidence quality and boundary

| Label | Meaning in this report |
|---|---|
| **Implemented artifact** | Present in the local source tree; may still be unverified on native iOS. |
| **First-party claim** | A vendor, Apple, Census, or regulator says this about its own product/rule/data. |
| **Scenario assumption** | An author-selected economics value; not observed sales, cost, or behavior. |
| **Inference** | A decision hypothesis derived from artifacts or source claims; requires testing. |
| **Unknown** | No trustworthy evidence collected yet. |

### What exists in the workspace on December 29

- Native SwiftUI/SwiftData source for local jobs and drafts, quote versions, selected photos, reply notes, PDF/JSON/image-copy exports, help/privacy content, and local deletion/recovery flows.
- `ScopeReceiptCore` has portable money, version, import, media, and export rules. Photos are constrained, copied into app-owned storage, and re-encoded to selected derivatives with a metadata policy.
- The source README reports **56 portable Swift tests in eight suites passing** and a portable release build/static checks passing. The current evidence record explicitly says native iOS typecheck, Xcode tests, simulator/device execution, and release readiness are **NOT established** on this Linux host.
- No remote customer approval link, owner account, cloud sync, billing, CRM integration, analytics, deployment, or release exists.
- No participant interviews, workflow observations, paid users, payments, renewals, real CAC, or retention are recorded. Provider spend is not available; it must remain unknown rather than estimated.
- Existing validation gates already say G2 native validation is not run, G3 workflow testing is not started, and G4–G6 remote/billing/expansion are not met. Preserve these gates.

### Method

I audited the local product and economics artifacts and checked current first-party vendor pages, Apple distribution/policy pages, Census material, FTC privacy guidance, and public name-search results on December 29, 2026. I did **not** create accounts, conduct hands-on competitor tests, contact businesses, collect customer data, publish, advertise, or spend money. Competitor features are attributed as claims, not confirmed product behavior.

## 2. Product and customer problem

### Narrow initial customer

**Test target:** owner-operators doing residential deep-clean or move-out work, personally responsible for scope and customer communication, already quoting through text/email/another simple tool, using an iPhone, and able to describe a recent arrival exception. Exclude crews needing dispatch, buyers seeking invoicing/payments, and businesses already satisfied with an equivalent workflow.

The most useful qualification is not “owns a cleaning company.” It is **has enough recent and upcoming scope exceptions to test repeat usage**. Record the last 30-day frequency and whether three relevant jobs are expected in the test window. Do not enroll people who must invent an example.

### Job to be done

> When I arrive and the actual condition is outside the agreed scope, help me document the original agreement, show a clear choice between additional work and the original scope, and keep any response associated with the exact quote version—without making me migrate my operating system.

The full value chain is:

1. Show the original scope and price.
2. Describe the newly observed condition without implying fault.
3. Give explicit choices, prices/time and exclusions.
4. Attach only relevant, intentionally selected photos.
5. Share a readable request through a trusted channel.
6. Record the exact response/version and distinguish customer-reported or operator-entered facts from independently verified events.

### Product promise that is safe today

**Current, implemented promise:** prepare and preserve a local, version-specific arrival-scope request and export a record the operator can share. A share-sheet handoff is not delivery, identity verification, customer approval, legal enforceability, or payment.

**Future promise, only after Stage B is implemented and tested:** “The customer can respond through a time-limited link and the server records that response against a specific published version.” Even then, the service should not call a response a verified signature, legal approval, or proof of who controlled the link unless those properties are separately established.

### What not to build as a rescue

Do not add scheduling, dispatch, invoices, service payment collection, CRM, routes, payroll, AI price estimates, team seats, broad photo storage, or “proof”/legal-protection claims to make the metrics look better. Any would expand the buyer, system, compliance scope, and competitor set. If the narrow workflow loses to a competent baseline, stop or revise only one evidenced assumption.

## 3. Market and alternatives

### Market size: do not publish a TAM yet

Census 2024 nonemployer tables report **1,173,265 U.S. nonemployer establishments** in **NAICS 56172, Janitorial Services**, including **1,146,812 individual proprietorships**. That category is not the ScopeReceipt target: it includes multiple kinds of janitorial and cleaning work and does not isolate solo iPhone-using residential deep-/move-out cleaners who face frequent scope changes and reject existing tools. A broad trade count multiplied by an assumed $19 price would be a misleading TAM.

Use a bottom-up serviceable-market equation only after screening data exists:

`qualified owner-operators in launch geography × share with recurring arrival exceptions × share dissatisfied with their current workflow × iOS fit × paid conversion × realized annual net revenue`

At present, every multiplier after the broad industry denominator is unknown. The accessible market is therefore **unmeasured**, not “millions of customers.” The correct first market is the people who can show the workflow, not everyone in NAICS.

### Current alternatives (vendor-published pages, checked December 29, 2026)

| Alternative | Vendor-public position | What it means for ScopeReceipt | Evidence limit |
|---|---|---|---|
| **Current text + camera roll + notes/PDF** | Usually no separate vendor bill, but could be slower or lose version association. | This is the strongest baseline. Measure the operator’s best adequate process, not a deliberately weak baseline. | No observation yet. |
| **ServiceM8** | US pricing page advertises a free plan with one user and up to 30 new jobs/month; pricing/features include quotes and customer online acceptance, and the grid lists quote options. | A free, feature-rich alternative is directly relevant. “Quote options,” “approval,” and “photos” cannot be positioned as novel by themselves. The question is whether setup and execution are materially faster for this narrow moment. | Claims from its public pricing page, not account-level testing. |
| **Maidily** | Pricing page advertises Free (10 jobs), Start ($29/month, 50 jobs), Grow ($49/month, 150 jobs), and Scale ($99/month, 250 jobs). Specialty-cleaning pages market flexible quotes, before/after photos, notes/checklists, and online quote approval. | This is a close vertical competitor. If a target already uses it, an unintegrated second app is likely duplicate entry. | Plan entitlements and actual revised-scope experience remain untested. |
| **Jobber** | Quotes feature pages market mobile quote creation, optional line items/add-ons, attachments, and client online approval. | General field-service products can already express options and approvals; differentiation must be workflow speed and clarity, not generic capability. | Product/plan access was not hands-on checked. |
| **ScopeReceipt itself** | Stage A supports local frozen versions and operator-entered notes, not remote approval. | It is currently a local record-preparation tool, not a customer-facing approval system. | Stage A native runtime is not verified; no customers. |

### Differentiation hypothesis—must be proven

1. **No CRM migration:** works alongside a cleaner’s current quoting process.
2. **Exception-first path:** a short, dedicated arrival flow, not a full job-management setup.
3. **Decision clarity:** same screen/request shows original scope and price vs. added work and revised total, plus explicit exclusions.
4. **Version integrity:** edits create a new snapshot; an outside reply is tied to the version the operator says it concerns.
5. **Privacy restraint:** selected still photos and metadata-stripped derivatives, local Stage A storage, no unnecessary analytics.

None is a defensible moat without repeated paid use, low support, and better performance than a competitor configured for the same job. A deep CRM may become the right product for the buyer, making ScopeReceipt unnecessary.

## 4. Business model and pricing

### Core strategic question: is this recurring?

An arrival exception may be painful but episodic. A monthly subscription is appropriate only if customers use the product often enough or receive ongoing cloud value: live decision links, versioned response history, secure retention, cross-device access, and reliable support. Stage A has none of the cloud functions. Charging monthly for a local utility with rare use risks weak renewal and may not demonstrate ongoing subscription value under App Store rules.

Test these models **as hypotheses**, not a public price list:

| Model | Fit | Main risk | When to test |
|---|---|---|---|
| **One-time Pro unlock** | Best fit for a useful local-only workflow with infrequent events. | Lower lifetime revenue; must fund future maintenance; buyers may expect cloud sharing. | Only after local native verification and proof that a solo can use the utility repeatedly without cloud. |
| **Annual subscription** | May lower perceived monthly friction for recurring seasonal cleaners. | Collects more upfront but does not solve low frequency; annual commitment can conceal poor value/retention. | Only after observed repeated use and real month-two/90-day retention. |
| **Monthly cloud subscription** | Potentially fits hosted links, sync, revocation, privacy operations, and support. | App Store fees, retention, cloud cost, customer-data liability, high churn, and support burden. | Only after the remote service exists, security/deletion gates pass, and customers pay for the ongoing service. |
| **Pay-per-job/credit** | Could fit episodic use. | More complex product and payment mechanics, could make the urgent moment feel toll-gated, fees may make small payments unattractive. | Defer; first compare one-time vs. monthly paid offers with real customers. |

**Decision recommendation:** do not lock $19/month. On today’s evidence, retain $19 only as a **research scenario**. First compare local one-time value vs. cloud recurring value. If a workflow is used fewer than several times per month, it must either save a high measured amount per case, prevent costly rework that users independently attribute to it, or be priced as an occasional-use utility. Do not claim that it prevents disputes.

### App Store and operating costs

- The in-app subscription unlocks software functionality, so model it as a digital-product distribution issue, distinct from a cleaner’s physical cleaning invoice. App Review rules describe In-App Purchase requirements for unlocking app features and an ongoing-value standard for auto-renewable subscriptions.
- The Small Business Program advertises a 15% commission for eligible participants; model 15% conditionally, and retain a 30% sensitivity until the actual enrollment/terms are known. Do not assume the founder qualifies or that a web checkout avoids Apple policy.
- Apple Developer Program membership is an additional recurring launch cost (current public US listing: $99/year); it is not in the inherited economic model. Signing, membership, taxes, customer support, legal/privacy review, insurance, payment disputes, backup/recovery, and actual cloud pricing must be added from real quotes before a launch budget.
- If accounts are created, Apple’s account-deletion rule applies. The project’s Stage B deletion requirement is a release gate, not a future “nice to have.”

## 5. Marketing, distribution, and brand

### Brand decision (do this before external marketing)

Targeted public searches found:

- A web property indexed under **ScopeReceipt** describing a free, privacy-first project-profit/scope-creep calculator for freelancers, consultants, creators, contractors, and small agencies. This is adjacent to the same broad scope/quote problem, but not the cleaning-specific product. Its `/about` route returned “This app isn’t live yet” when opened on December 29, while indexed pages describe a calculator and paid templates; those states conflict, so current live/commercial activity is not established.
- A separate **ScopeReceipt** open-source MCP-server listing. Its purpose is to record whether an AI agent read a document corpus; it is not a cleaning-business product, but it creates an additional exact-name search collision.
- No matching App Store result was surfaced in the targeted search. That is not trademark clearance.

The first result is not necessarily a same-feature competitor, but exact-name search confusion is already present. **Keep ScopeReceipt as an internal folder/code name only until cleared.** Before a public name, perform USPTO exact/phonetic/similar-mark clearance, domain and App Store searches, and counsel review where appropriate. Do not spend on domains, paid media, icon production, or trademark filing under the current name before that decision.

### Positioning

**Working one-sentence description (not a quantified claim):**  
“A focused arrival-change record for solo residential cleaners: keep the original quote, show the added-work choice, and save the response with the right version.”

**Use this only if tests support it:** “without moving your whole business into another CRM.”  
**Avoid:** “legal protection,” “proof of customer consent,” “guaranteed approval,” “stops chargebacks,” “cuts disputes,” “saves X minutes,” “first/only,” “AI-powered,” or “secure” as an unqualified promise.

### Channel order (low-cost learning before paid acquisition)

1. **Permissioned owner conversations and paired tests.** Learn from the participant’s last real exception; don’t count an interview, waitlist signup, or stated interest as a sale.
2. **Cleaning-owner communities and educators.** ISSA Residential (formerly ARCSI) is a relevant professional ecosystem with education, peer content, and scheduled events. Ask organizers first; do not scrape member lists, spam groups, or assume event access is free.
3. **A narrow landing page and helpful tool.** Publish an example scope-change checklist/text template (clearly not legal advice) and a short product walkthrough after the name and workflow are validated. Track qualified owners, not generic traffic.
4. **App Store discovery after the app is real.** Use a precise title/subtitle, real screenshots showing original vs. changed scope, honest descriptions, and App Store Connect analytics/product-page experiments. Measure install→first complete request, repeat use, paid conversion, refunds, support time, and month-two renewal. Do not optimize downloads alone.
5. **Paid campaigns later.** No CPI or CAC is known. Do not buy ads until observed paid-cohort contribution supports six-month payback after full founder time.

### Launch funnel and metrics

| Stage | Event (pseudonymous, minimal) | Decision metric |
|---|---|---|
| Qualified reach | Qualified owner visit from a named source | Cost/time per qualified owner; not impressions |
| Start | Completed first local job/request | Time to first value; failed setup share |
| Use | Correct request ready for sharing | Active preparation time vs. strongest baseline; completeness |
| Repeat | A second and third distinct scope-change workflow | 30/60/90-day active-use cohorts; median relevant-event frequency |
| Pay | Real, non-refunded charge in production | Paid conversion and contribution, separate from sandbox |
| Retain | Month-two and 90-day renewal/use | Renewal, churn, refund, support minutes by cohort |
| Economics | Acquisition + initial service + recurring support cost | CAC payback using attributable hours and cash |

Do not collect customer text, interior photos, addresses, names, access codes, or decision content as analytics. Event names can be generic (`request_created`, `export_prepared`, `reply_note_recorded`) and pseudonymous. Use aggregate counts only if they are needed and consent/notice is sound.

## 6. System design and data lifecycle

### Current Stage A system

`SwiftUI screens → ScopeReceiptCore domain rules → JobStore (SwiftData aggregate) → app-owned media/journal → export adapters → iOS share sheet`

It is deliberately local-first. JobStore owns explicit save/rollback and version append operations; media adapters own photo preflight and derivative creation; export adapters check all selected media before output. The store’s `ExternalReplyNote` is an operator-entered record, not a verified customer decision. Existing design and source boundaries are good for a local product and should remain the engineering baseline.

### Stage B reference architecture (not implemented or selected)

`Owner iOS app ↔ authenticated API ↔ transactional database + private object storage`  
`Customer browser ↔ version-scoped, expiring bearer capability → read-only request + one decision submission`

No provider or cloud stack is selected here. Selection should follow acceptance tests, data-location/deletion behavior, backup semantics, cost quotes, and security review—not a preference for a fashionable backend.

#### Minimal service model

- **OwnerAccount/Tenant:** authenticated owner ID; all records carry tenant ownership.
- **Job:** owner ID and local opaque job ID; no public enumeration.
- **ScopeVersion:** immutable snapshot, version number, exact quote data, selected-media manifest, creation timestamp, `contentHash`, and a server publication state.
- **MediaObject:** private object key, type, byte/pixel limits, derivative metadata status, and purge deadline. Never expose bucket paths publicly.
- **DecisionLink:** server-generated random token, hash at rest, version ID, expiry, revoke/supersede state, created/revoked time, and last-access/abuse counters. Token grants only one frozen version; it must not list jobs.
- **DecisionEvent:** append-only decision (`add`, `original`, `contact-first`) with server time, device-reported time separately labeled, request/idempotency ID, version ID, and provenance “submitted through link; link possession does not independently establish identity.”
- **DeletionJob:** durable tombstone/purge task and retry state for media, version snapshots, and records; report purge completion rather than silently pretending it succeeded.

#### Invariants

1. An operation can read or mutate only rows owned by its authenticated tenant or its one explicitly scoped link.
2. Publication freezes a snapshot; editing creates a new version and never rewrites an earlier response.
3. Server time decides link expiry. Client timestamps remain device-reported.
4. One live decision per version, with idempotent retry keys; repeated identical submission returns the original result, conflicting retry cannot overwrite it.
5. Publish/revoke/decision/supersession are transactional. A decision committed before a later publish remains associated with its old version; stale links never redirect to a new quote.
6. A timeout means **unknown/pending**, not success or failure. The owner UI shows the last retrieved server state/time and reconciles safely on retry.
7. A share-sheet handoff, outbound SMS/email, page open, link access, and decision submission are separate events. Never infer delivery/read/identity from one another.
8. No unselected camera-roll media is uploaded. An image derivative and its metadata/privacy check complete before it can be frozen/published.

#### Security/privacy baseline

- HTTPS; least-privilege owner authentication; server-side authorization on every tenant/job/version relationship; no owner secrets in app logs.
- Capability tokens should have high entropy, short expiry, revocation, non-enumerable identifiers, safe retries, and redaction from application logs, error reporting, referrer headers, analytics and support screenshots. Treat any forwarded link as compromised until revoked.
- `Cache-Control: no-store`, `Referrer-Policy: no-referrer`, no third-party pixels/analytics on approval pages, and rate/abuse limits for view and submit endpoints.
- Customer page should make scope, both choices, amounts, version/reference, expiry and no-response meaning obvious; never preselect a decision. Human-readable status must distinguish a decision from “not reached,” “expired,” “revoked,” “unknown,” and “unpublished revision.”
- Encrypt transport and stored data through the chosen platform; verify backups, service operator access, regions, deletion propagation, and incident response in provider terms and tests. A provider’s marketing phrase is not a verified deletion guarantee.
- Keep privacy notice and App Store privacy answers aligned with actual data flows and third-party SDK behavior. Collect only what the workflow needs, limit access, define retention, and provide a usable deletion path.
- The current design’s 30-day remote purge is a **target, not verified behavior**, and conflicts with a product promise to keep durable scope/decision history. Test whether owners need the record for longer; distinguish active link lifetime, hosted media lifetime, and operator-export retention. Obtain privacy/legal review before real customer records.

## 7. Engineering plan and release evidence

### G2 — native local product (first engineering gate)

1. Use an actual compatible Mac/Xcode/iOS 18+ simulator; record versions and commands. The present Linux host has no `xcodebuild` or Apple SDK.
2. Build and run existing native unit/UI tests, not just syntax parsing and portable Swift tests.
3. Test SwiftData save/reload, migration failure, multi-job data, import cancellation/recovery, locked device, disk-full/readonly failures, image formats/orientations/metadata, PDF pagination, share cancellation, delete tombstones, backup/restore, and accessibility.
4. Run Dynamic Type at accessibility sizes, VoiceOver, right-to-left, contrast, reduced motion/transparency, light/dark, narrow devices, camera unavailable/denied, and permission flows on real or simulator devices.
5. Pass only if correctness, recovery, privacy, and accessibility work; a green build alone is not G2.

### G3 — workflow proof (permission required)

Retain the project’s proposed 20 qualified owners as a **small decision sample**, not market-size evidence. Use consented synthetic cases with equivalent known fields, counterbalanced method order, and the participant’s strongest adequate current method. Do not use real interior images until separate data authorization and a matching data-control review.

Capture per participant:

- recent exception frequency, baseline tools and current spend (no leading),
- setup time, active preparation seconds, technical wait, failures, completeness,
- correct version/job/recipient association and comprehension,
- whether the operator expects another exception and actual completed real-use count,
- support/help minutes and what did not work.

Existing proposed pass target—≤90 seconds active preparation and ≥2× faster than the strongest adequate baseline, with no critical safety failure—is a **hypothesis gate**, not a published speed claim. Any wrong job/version association, hidden alternative, false delivery/approval implication, or lost content fails regardless of speed.

### G4 — remote service (only if G3 passes)

Specify and test owner auth, tenant isolation, scoped links, expiry/revocation, version publication/supersession races, idempotency, timeouts, rate limiting, token leakage, account deletion, purge and recovery, restore, support/abuse reporting, actual provider backups, privacy disclosures, real-device network behavior, cost monitoring, and incident runbooks. No real client records before this gate.

### G5/G6 — real billing and scale

- TestFlight and StoreKit sandbox validate mechanics only; they are not paid customer evidence.
- Only a separately approved compliant production release can establish real software payments.
- Track payment, refund, renewal, and usage separately. A proposed threshold of 8/20 testers paying $19 and renewing into month two is not a profitability threshold by itself.
- Require an observed cohort’s fully loaded CAC payback ≤6 months and a further 90-day retention view before broadening distribution.
- Do not quietly raise price or add features to salvage a failed gate; record the failed assumption and stop/revise.

## 8. Profit and unit economics

### Existing model (December 23 assumptions, not new evidence)

The project’s inherited model assumes $19/month, 2,500 qualified visitors/year, 12% visitor-to-trial, 40% trial-to-paid, 6% monthly churn, 3% refunds, $1.25 service cost per paid month, $0.20 per trial, $75 fixed cash/month, and $150 acquisition cash/month. It values the founder at $50/hour: 12 acquisition hours and 16 maintenance hours/month, 7.2 minutes support per active payer-month, 15 minutes onboarding per new payer, and 3 minutes intake per trial. It models a conditional 15% platform fee and a 30% sensitivity.

| Existing base-case result | Hypothetical value |
|---|---:|
| New paid starts/year | 120 |
| Gross billings/year | $11,999.82 |
| Recurring cash contribution before founder time | $6,344.39 |
| Economic surplus after recurring valued founder time | **−$16,495.03** |
| After $13,000 modeled startup allowance | **−$29,495.03** |
| Month-12 active payers expected | 87.35 |
| Fully loaded marketing CAC/start | $75 |
| Support-adjusted contribution/month at $19 | $8.42 |
| Six-month contribution before fixed cost | $43.50 |
| Maximum modeled CAC for six-month recovery after initial service | $24.25 |
| First modeled payback month | 19 |

These arithmetic results were reproduced by the existing offline model, including its 56 inherited checks. They are **not** sales, profit, LTV, CAC, cash payroll, tax, or demand evidence. Taxes, insurance, legal/security incidents, devices, actual provider quotes, and exceptional support are excluded. The existing model does not include Apple’s current $99/year developer membership.

### New price sensitivity (same unvalidated demand/cost assumptions)

`Monthly contribution = price × (1 − 3% refund) × (1 − platform fee) − $1.25 service − (0.12 h × $50/h support).`

Six-month cohort contribution sums that amount with 6% monthly churn. **The price changes do not alter conversion or churn in this model**, which is a strong simplifying assumption, not a claim.

| Price / month | Contribution per paid month @15% fee | Six-month contribution | Max CAC for six-month payback after $19.25 initial service | Gate at modeled $75 CAC? |
|---:|---:|---:|---:|---|
| $9 | $0.17 | $0.88 | **−$18.37** | No |
| $19 | $8.42 | $43.50 | **$24.25** | No |
| $29 | $16.66 | $86.12 | **$66.87** | No (close; $8.13 over) |
| $39 | $24.91 | $128.73 | **$109.48** | Yes in this arithmetic only |
| $49 | $33.15 | $171.35 | **$152.10** | Yes in this arithmetic only |

At a modeled 30% platform fee, the maximum CAC ceilings are $9.96 at $19, $45.06 at $29, and $80.15 at $39. These are not pricing recommendations or Apple billing determinations. Higher price can lower conversion or increase churn; the model does not know.

### Steady-state break-even sanity check

At the inherited funnel, `2,500 × 12% × 40% / 12 = 10` new paid starts/month. With 6% monthly churn, the simplified long-run stock is `10 / 0.06 ≈ 167` active payers. At $19 and the 15% fee case, those accounts generate about `$1,403/month` after per-payer service and valued support. The inherited non-payer costs at that 10-start volume are about `$1,818/month` after acquisition, maintenance, onboarding, trial intake/service, and fixed cash. So the recurring steady-state scenario is still roughly **$415/month negative** before startup, tax, and excluded costs.

The same arithmetic at $29 would be about **$959/month positive** only if 10 paid starts/month, 6% churn, 15% fees, $75 CAC, support cost, trial conversion, and all other assumptions remain unchanged after the price rises. None is observed; this is a reason to test a price hypothesis, not a case for setting $29.

### Scale stress: 1,000 active payers

At 6% monthly churn, 1,000 active payers require 60 paid starts/month just to replace churn. With the inherited 12% trial and 40% trial-to-paid rates, that needs 1,250 **qualified** visits/month. Maintaining the inherited per-start CAC implies $4,500/month acquisition spend/time-equivalent. At current support load, 1,000 payers require 120 support hours/month. Including acquisition, maintenance, onboarding, and trial intake, the model implies about **230.5 founder hours/month**, before extraordinary incidents.

The 15% fee case yields approximately $1,886 monthly economic surplus at $19 after the modeled labor/costs, or about $10,131 at $29, assuming the same 1,000 payers and economics. These are not forecasts: achieving 1,000 customers, 60 monthly starts and unchanged support/conversion is unproved, and 230 hours/month requires meaningful staffing or support reduction. This reveals that “tiny software cost” does not mean “easy solo profit.”

### Profit conclusion

**Current answer: no credible profit estimate; the base scenario is negative.** A future profitable small SaaS is arithmetically possible at higher prices, lower fully loaded CAC, lower support burden, or stronger retention, but no combination is validated. The $19 plan fails payback even before fixed overhead in the stricter cohort gate. The most actionable economics experiment is not “spend more on ads”; it is determine whether (a) customers repeat enough to justify a subscription, (b) an actual acceptable price exceeds the observed acquisition/support burden, and (c) the product can hold onboarding and support minutes low without sacrificing trust.

## 9. Risk register and stop conditions

| Risk | Impact | Current signal | Control / stop condition |
|---|---|---|---|
| Exact name collision | High brand/search confusion and possible rights conflict | Exact-name web and open-source records found | Rename or complete clearance before public brand spend |
| Free incumbent handles the job | High; weak differentiation | ServiceM8 free tier advertises quote options and online acceptance | Compare against the strongest adequate configured baseline; stop if no material advantage |
| Exceptions too rare for subscription | High churn / low repeat revenue | Frequency unknown | Measure past and forward exception counts; reject subscription if repeat use is weak |
| Duplicate entry | High adoption friction | Existing users already have CRM/quote tools | Target non-CRM operators first; observe setup and re-entry; don’t add integrations without proof |
| False approval / stale version | Critical trust and dispute risk | Stage B does not exist | Block real links until transactional race/retry tests and terminology pass |
| Link forwarding/impersonation | High privacy and attribution risk | Bearer link is planned | State possession does not prove identity; expire/revoke; minimal fields; abuse controls |
| Private home imagery | High privacy exposure | Selected photos are part of workflow | Minimize, no analytics upload, user preview, derivative policy, retention and deletion tests |
| Deletion promise mismatch | High trust/legal risk | 30-day target vs. durable-record promise | Separate link/media/record retention; test need; verify backup purge before launch |
| Native iOS defects | High; portable checks insufficient | Apple SDK/simulator run unavailable in current host | Require G2 Mac/Xcode evidence before external pilot |
| Acquisition and support costs exceed contribution | High; current scenario fails | $75 CAC vs. $24.25 six-month ceiling at $19 | Count founder hours and support; no paid campaign until observed payback |
| Subscription/App Store mismatch | Medium/high | Local-only use may be episodic | Choose one-time vs. recurring by actual ongoing value and current App Store rules |
| Overclaiming “proof” | High customer trust / legal risk | Outside reply notes are operator-entered | Use provenance labels; never imply verified identity, delivery, approval, or enforceability |

**Stop immediately** for a wrong job/version association, unauthorized disclosure, false approval status, missing selected photo, or a release that cannot honor deletion claims. **Stop the subscription thesis** if verified owners have infrequent exceptions or a free incumbent is adequate. Do not broaden scope to avoid a stop.

## 10. Recommended execution order

1. **Brand hold:** keep the current name internal; conduct exact/phonetic USPTO and storefront/domain clearance or choose a new name.
2. **Native G2:** run the existing QA runbook on Mac/Xcode, repair failures, and preserve logs. Do not infer platform readiness from Linux tests.
3. **Permissioned discovery:** approve recruitment, consent, incentive, and synthetic/redacted case handling separately. Interview 20 qualified owners and retain negative results.
4. **Paired preparation test:** compare current method, any actually available incumbent, and ScopeReceipt on equivalent cases; measure setup, active time, wall time, completeness, and failures.
5. **Price/value test:** after showing a usable, accurately described product, compare an actual one-time local offer and a recurring cloud-service offer. Do not count stated willingness or sandbox as revenue. No fake checkout or misleading pre-order.
6. **Proceed/stop decision:** require workflow win plus repeated event frequency and a plausible paid-model path. If only the local utility wins, evaluate one-time unlock; if only hosting creates value, estimate and test Stage B before pricing.
7. **Build Stage B:** only after gates pass and separate provider/budget/security/deployment permissions. Keep the API and data model version-scoped and minimal.
8. **Limited real billing:** publish support/privacy/deletion and current App Store disclosures; test real payments/refunds/renewals after legal and release approval.
9. **Scale gate:** only if observed CAC payback is ≤6 months and 90-day behavior supports retention, with human support cost included.

## 11. Source register

### Local project evidence (read December 29, 2026)

- `README.md` — implemented scope and unimplemented Stage B/release claims.
- `docs/research/research-brief.md`, `docs/research/economics.md`, `research-models/inputs.json`, `research-models/economics.py` — inherited study, assumptions, calculations, and explicit unknowns.
- `docs/engineering/architecture.md`, `docs/engineering/interfaces.md` — Stage A boundaries and trust semantics.
- `docs/validation/next-phase-plan.md`, `docs/validation/validation-protocol.md`, `docs/validation/acceptance-matrix.md`, and `evidence/implementation-verification.json` — gate state and test limits.
- `research-models/strategy_sensitivity.py` and `research-models/strategy-sensitivity.json` — new independent, reproducible sensitivity calculations in this continuation.

### External first-party sources checked December 29, 2026

1. [ServiceM8 US pricing](https://www.servicem8.com/us/pricing) — advertised plan limits and quote/acceptance capabilities.
2. [Maidily pricing](https://www.maidily.com/pricing/) — advertised current plan/job limits.
3. [Maidily specialty cleaning](https://www.maidily.com/solutions/specialty-cleaning/) — vendor-marketed specialty quotes, photos, and workflow.
4. [Jobber quotes](https://www.getjobber.com/features/quotes/) — vendor-marketed quote options and online approval.
5. [2024 Census nonemployer table, NAICS 56172](https://data.census.gov/table/NONEMP2024.NS00NONEMP?codeset=naics~56172&g=010XX00US) — 1,173,265 broad nonemployer establishments, including 1,146,812 individual proprietorships; not a target-market count.
6. [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) — in-app purchase, digital functionality, and subscription requirements; re-check before release.
7. [Apple App Store Small Business Program](https://developer.apple.com/app-store/small-business-program/) — conditional reduced commission program and eligibility.
8. [Apple Developer Program enrollment](https://developer.apple.com/programs/enroll/) — current membership terms/pricing.
9. [Apple account deletion in apps](https://developer.apple.com/support/offering-account-deletion-in-your-app/) — requirement when an app supports account creation.
10. [Apple App Store Connect App Analytics](https://developer.apple.com/help/app-store-connect/view-app-analytics/) — product-page and acquisition measurement features.
11. [Apple Photos picker guidance](https://developer.apple.com/documentation/photokit/bringing_photos_picker_to_your_swiftui_app) — selected-media workflow and privacy boundary.
12. [FTC, Protecting Personal Information: A Guide for Business](https://www.ftc.gov/business-guidance/resources/protecting-personal-information-guide-business) — practical data-minimization/security guidance.
13. [USPTO trademark search](https://www.uspto.gov/trademarks/search) — official search starting point; this report is not a clearance opinion.
14. [ScopeReceipt-named web property: About](https://aicontest1.com/about) and [privacy policy](https://aicontest1.com/privacy) — exact-name, adjacent-category collision; indexed details and direct-route status conflict.
15. [ScopeReceipt-named MCP listing](https://glama.ai/mcp/servers/QiuCing/scopereceipt) — separate exact-name public listing; not a cleaning-app feature comparison.
16. [ISSA Residential](https://www.issa.com/residential-cleaning/) and [2027 Residential Cleaning Events](https://www.issa.com/residential-cleaning/events/) — possible permissioned learning/distribution ecosystem, not free lead access.

## Final recommendation

**Do not launch yet.** Preserve the narrow product, but handle the name collision before any public branding; verify native iOS on a Mac; then run a permissioned comparison against the best real baseline. The business case should advance only if recurring exception frequency, workflow speed/completeness, actual paid behavior, observed CAC, support hours, and retention jointly support the model. On current evidence, Stage A is a promising engineering artifact, not a proven customer solution or profitable business.
