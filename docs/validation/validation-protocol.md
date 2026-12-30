# Validation protocol — proposed gates, not executed

**Project:** ScopeReceipt, working name. **Protocol written:** December 23, 2026.
**Current status:** Stage A native source implemented; portable/static checks pass, but native iOS and all external/commercial gates are NOT RUN. No interview, field test, outreach, advertisement, purchase, payment or deployment has happened.

The approved design permitted the bounded local Stage A implementation only. The ordered gate prerequisites, evidence requirements and unresolved approvals are collected in the [next-phase plan](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/next-phase-plan.md).

## 1. Permission boundaries and outcomes

Design approval permits the bounded local implementation described in [the design](/home/kiki/appleDev/IOS/ScopeReceipt/docs/superpowers/specs/2026-12-23-scopereceipt-design.md), and that source implementation exists. It does not permit contact with businesses or use of their private client data. Obtain separate approval before recruiting testers, deploying a service, creating external accounts, collecting client images or spending any budget below.

Possible outcomes are proceed to the next small gate, revise one stated hypothesis, or stop. Failure must not automatically add CRM/invoicing/AI features. Maintain a dated decision log and record negative results.

## 2. Qualification and safe evidence

Proposed sample: 20 consenting owner-operators doing residential deep-/move-out work who can show a relevant recent exception and describe their actual quote/communication process. Seek a redacted artifact from the last 30 days and establish whether they have enough upcoming exceptions to test three real jobs. Exclude buyers already satisfied with the same workflow or requiring a team/CRM migration. Record exclusions rather than substituting friends to fill a quota.

Use synthetic or properly redacted artifacts for preparation tests. Do not solicit addresses, access codes, client names, mail, children or private interiors unless a specific permitted pilot truly requires them and data controls are ready. Operator access to a photo does not automatically authorize this service to receive or reuse it.

### Interview prompts — no leading promises
- Walk through the last time arrival conditions did not match the quote.
- What did you send, what did the customer understand and what happened next?
- Show the current record with personal information removed. Which step consumed active time?
- What do you already use and pay for? What would make another tool unnecessary?
- How often did this happen in the past month? What if the customer never responds?
- What work would remain outside a two-option request/receipt?

A survey yes, waitlist signup, competitor subscription or story of a dispute is not counted as payment to this product.

## 3. Paired workflow test

Compare three methods where practical: current adequate process; an adequate incumbent configuration; proposed ScopeReceipt. A competitor's advertised capability is not a hands-on test. Access to a competitor account or trial requires explicit authorization; do not create one silently.

Give each participant two equivalent synthetic cases with known required fields. Counterbalance order to reduce practice effects. Include photo capture/import and verification of all selected assets, baseline, additions/exclusions, money/time and correct job association. Record setup time separately so a product is not credited for hiding costly onboarding.

Measure:
1. **Active operator preparation time:** from opening the relevant job/case to a complete correct request actually ready for its intended handoff. Report median and individual results; do not discard failures.
2. **Technical wall time:** includes import/download/network delays. Record failed/queued work explicitly.
3. **Customer-response elapsed time and comprehension:** separate measure; never fold it into an advertised 90-second completion promise.
4. **Safety/completeness:** correct recipient/job/version, both alternatives, totals, image durability and honest decision provenance. Any critical misassociation is a failed case regardless of speed.

Proposed pass: ≤90 seconds active preparation and ≥2× improvement versus the strongest adequate baseline, without a safety regression. Use within-participant comparisons; a small selected sample does not establish population effect or general demand. Stage A can test preparation/export only, not live remote acceptance.

## 4. Remote pilot gate

Before real client data: deploy only with separate permission; pass the remote acceptance matrix; implement owner access, scoped links, expiry/revocation, privacy notice, reporting/support and deletion; rehearse recovery and incident handling. Confirm the provider's actual backup/deletion behavior. Never represent planned controls as deployed.

Record each job's real request, version, response latency, alternate contact method, no-response cases, duplicate-entry burden, customer-link refusal, missing media and support time. A non-response is not approval or proof of customer satisfaction. Correctly detecting an unanswered request can be a successful technical case but does not establish commercial value.

## 5. Real payment and retention gate

Proposed threshold: of the 20 qualified active testers, at least eight make a **real, non-refunded $19/month software payment**, use the workflow on at least three real jobs, and renew into month two. No bundled free work or compensated/test purchases counted. Follow a further 90 days before assuming durable retention or pushing annual plans.

TestFlight/sandbox purchases are excluded: they test billing behavior without actual charges. A limited compliant real-billing release, separately approved, must exist before this gate is measurable. If an independently permitted paid concierge exercise is used earlier, label it service-value evidence, not app revenue/retention. Do not circumvent Apple rules or sell an unavailable software subscription under a misleading description.

## 6. Acquisition/support economics — explicit stop gate

The inherited recruitment allowance of **$150 cash + 10 founder hours at $50/hour** is a proposed cap, **not spending authorization**. At eight retained buyers that is $81.25 in allocated recruitment cost each before initial service. Track failed contacts, community permissions, setup, trial intake, refunds and onboarding as well as successful sales. Community/directory existence is not free channel access.

The reproducible base model has $75 marketing acquisition cost/start, another $19.25 attributed onboarding/intake/trial service and $8.4155 support-adjusted monthly contribution before fixed costs. At 6% monthly churn, six months return only $43.50/start before fixed costs. The $94.25 initial total fails six-month recovery; the equivalent marketing-only ceiling is about **$24.25**, assuming the other inputs hold. These are scenarios, not observed CAC/LTV. Do not double-add these costs to the annual model.

Require ≤6-month payback using **observed cohort contribution**, not industry CPI, gross revenue or a no-churn extrapolation. Passing this before-fixed-cost gate still does not prove whole-business profitability. Do not relax it quietly because eight people paid.

## 7. Stop conditions

Stop if any material condition persists:
- Existing tools are adequate, the native flow does not safely save substantial time, or duplicate entry remains necessary.
- Exceptions are too infrequent for repeat use or users want only a one-time template.
- Customers distrust/refuse the link or the actual decision keeps happening elsewhere with no value from the service.
- Any customer/job/version misassociation, unauthorized disclosure or false approval appears. Pause external testing immediately for a critical defect.
- Paid and repeated use, month-two renewal or observed acquisition recovery misses the threshold.
- The pilot requires scheduling, billing, deep integrations or more complex legal/security promises to work.

## 8. Proposed experiment log fields

Use pseudonymous participant/job IDs; consent scope/date; qualification/exclusion reason; baseline tool; order/case; setup minutes; active seconds; wall seconds; completion/safety outcome; number of real jobs; decision provenance; support minutes; actual payment environment, amount and refund/renewal status; attributable acquisition effort/cash; and dated proceed/stop rationale. Avoid collecting unnecessary client content in analytics. This log schema is a plan, not evidence that any events occurred.

## 9. Current gate status

Planned gates are listed separately from observed results; portable tests and static checks cannot satisfy native or commercial gates.

| Gate | Status | Observed result or missing evidence |
|---|---|---|
| G0 design | Approved for bounded Stage A | Historical spec preserved; approval did not authorize Stage B deployment, real data, outreach, spending or billing. |
| G1 domain | Portable tests pass; native persistence NOT RUN | 56 portable Swift tests in 8 suites pass on the Linux Swift 6.4.2 toolchain. Native SwiftData tests are authored but NOT RUN. |
| G2 local slice | NOT RUN | Native build, simulator/device tests, relaunch recovery, permission denial, low storage, PDF pagination and accessibility checks require a Mac with Xcode per the [native QA runbook](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/native-qa-runbook.md). |
| G3 workflow | NOT STARTED | Requires separate approval for recruitment, consent and paired synthetic workflow tests using the [comparison worksheet](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/scope-change-comparison-worksheet.md). No participant has been observed. |
| G4 remote pilot | NOT IMPLEMENTED / NOT RUN | Stage B owner authentication, scoped version links, transactional decisions, revocation/supersession, retention/deletion, provider/budget/deployment approval and real-device network QA are absent. |
| G5 billing/limited release | NOT IMPLEMENTED / NOT RUN | No developer account, signing, compliant real billing or limited release exists. TestFlight/StoreKit sandbox, comped and test purchases are excluded from payment evidence. |
| G6 expansion | NOT MET | The modeled six-month cohort payback gate is false. No real payments, month-two renewals, observed cohort contribution or retention exist. |

Source IDs SR01–SR05, SR12–SR15 resolve in [the ledger](/home/kiki/appleDev/IOS/ScopeReceipt/docs/research/sources.json). Financial calculations are [reproducible offline](/home/kiki/appleDev/IOS/ScopeReceipt/research-models/economics.py).
