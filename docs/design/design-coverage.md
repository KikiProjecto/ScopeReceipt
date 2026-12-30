# ScopeReceipt UI/UX coverage and handoff

Checked 2026-12-23T21:32:26.145844+07:00. Stage A source and editable design companion—not a running iOS app.

## Product contract

- **Who:** solo deep/move-out cleaner documenting an arrival scope change.
- **Task:** preserve the original quote → describe the change → compare two quoted choices → freeze an exact local version → optionally record an outside reply.
- **Reading order:** exact job/version first; scope/amount comparison second; next safe action third. Privacy/provenance remains visible.
- **Direction:** restrained native utility. SwiftUI semantic typography, forms/lists/navigation, one teal accent. No decorative animation, external component stack or fabricated live service.
- **Platform:** iPhone-first iOS 18+, Swift 6; light/dark. Static 393-point primary frames, 320-point compact and enlarged-text specimens. iPad/landscape/RTL/VoiceOver/Dynamic Type behavior requires native QA.
- **Data:** all design examples are synthetic. No real client documents, messages or photos were imported.

## Editable and raster deliverables

- [Master](/home/kiki/Prototypes/ScopeReceipt-UI-2026-12-23.figcraft) — authoritative editable master, saved through FigCraft MCP.
- [Repository delivery copy](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/ScopeReceipt-UI.figcraft) — byte-identical, not a separate editable branch.
- [Static checks](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/ui-review/design-structure-checks.json) and [state/source ledger](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/ui-review/design-state-coverage.json).
- [Brand, components and screen companion](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/ScopeReceipt-Design-System.figcraft) — 4 pages, 863 nodes, 10 component sets, 35 components, 16 text styles, 31 variables, 6 prototype links and 1 flow; built through the FigCraft MCP server. [PNG exports](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/exports/refresh) and [MCP ledger](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/ui-review/figcraft-mcp-ledger.json).
- [Light overview](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/exports/light-contact-sheet.jpg), [dark overview](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/exports/dark-contact-sheet.jpg), [gallery](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/design-gallery.html).
- Four pages: 28 light states, 28 dark counterparts, eight component-library roots (including the primary variant set), and three adaptive specimens.
- 12 component definitions, 313 instances, 13 variables, five text styles and 171 saved interactions. Counts describe this revision, not test coverage.
- Final master was saved and freshly reopened with native FigCraft tools. No missing font families; Noto Sans available, **not embedded**. The SwiftUI app uses platform system fonts, not Noto Sans.

## State/source map

| # | State | Light / dark IDs | Native source |
|---|---|---|---|
| 01 | Jobs — empty | 36 / 546 | [JobsView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobsView.swift) |
| 02 | Jobs — active records | 57 / 609 | [JobsView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobsView.swift) |
| 03 | Jobs — archived empty | 86 / 588 | [JobsView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobsView.swift) |
| 04 | Jobs — search with no results | 107 / 567 | [JobsView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobsView.swift) |
| 05 | Draft editor — scroll all fields | 128 / 629 | [JobEditorView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobEditorView.swift) |
| 06 | Review exact version — before freeze | 200 / 701 | [ReviewView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/ReviewView.swift) |
| 07 | Frozen locally — version 1 | 230 / 731 | [VersionDetailView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/VersionDetailView.swift) |
| 08 | Outside reply — no choices preselected | 265 / 801 | [ReplyNoteView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/ReplyNoteView.swift) |
| 09 | Request — draft and frozen history | 296 / 863 | [JobDetailView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobDetailView.swift) |
| 10 | Export choices — exact version 1 | 322 / 889 | [VersionDetailView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/VersionDetailView.swift) |
| 11 | Discard unsaved outside reply | 332 / 899 | [ReplyNoteView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/ReplyNoteView.swift) |
| 12 | Delete one job — irreversible confirmation | 339 / 906 | [JobDetailView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobDetailView.swift) |
| 13 | Help, privacy and local device controls | 346 / 920 | [HelpView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/HelpView.swift) |
| 14 | Cannot open records — never reset automatically | 368 / 942 | [ScopeReceiptApp.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/ScopeReceiptApp.swift) |
| 15 | Photo selection — no sample photo fabricated | 375 / 949 | [JobEditorView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobEditorView.swift) |
| 16 | Photo load — progress and cancellation | 389 / 963 | [JobEditorView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobEditorView.swift) |
| 17 | Pending photo — dismiss and choose again | 403 / 971 | [JobEditorView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobEditorView.swift) |
| 18 | System-owned UI boundary — not simulated | 413 / 981 | [ActivitySheet.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Export/ActivitySheet.swift) |
| 19 | Outside reply — explicit operator input | 420 / 832 | [ReplyNoteView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/ReplyNoteView.swift) |
| 20 | Version 1 — append-only operator note | 451 / 766 | [VersionDetailView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/VersionDetailView.swift) |
| 21 | Review — scrolled to both quoted options | 486 / 988 | [ReviewView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/ReviewView.swift) |
| 22 | Amount error — preserve the editing buffer | 506 / 1008 | [JobEditorView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobEditorView.swift) |
| 23 | Job actions — archive or delete | 519 / 1021 | [JobDetailView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobDetailView.swift) |
| 24 | Delete all local data — explicit confirmation | 527 / 913 | [HelpView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/HelpView.swift) |
| 25 | Archived record — return to active | 534 / 1029 | [JobDetailView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobDetailView.swift) |
| 26 | Draft editor — saved on this device | 1092 / 1178 | [JobEditorView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobEditorView.swift) |
| 27 | Discard unsaved draft edits | 1164 / 1250 | [JobEditorView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobEditorView.swift) |
| 28 | Synthetic example — explicit replacement | 1171 / 1257 | [JobEditorView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobEditorView.swift) |
| New | Start similar request — scope-only carryover, fresh unsaved identity | native-only; no FigCraft specimen yet | [JobDetailView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobDetailView.swift), [JobEditorView.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/App/Features/JobEditorView.swift), [ScopeDraft.swift](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/Sources/ScopeReceiptCore/ScopeDraft.swift) |
| Prototype | Synthetic baseline-vs-receipt workflow comparison; no measured time or user evidence | responsive HTML; fictional cases | [scope-change-workflow-comparison.html](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/scope-change-workflow-comparison.html) |

## Prototype limits and intentional differences

The prototype preserves sample identity and amounts, targets, overlay/close actions and theme-specific routes. It is a **linked preset**, not a working app. Form taps may jump to a filled synthetic state; no arbitrary data entry, actual file import, customer response, remote approval, database save or export is implemented inside FigCraft. The headless presenter was not exercised. Native code, not generated FigCraft snippets, owns behavior.

Long screens use explicit vertical overflow. State 21 exposes both quotes without depending on initial viewport clipping. Static enlargement is not a Dynamic Type test; compact layout is not a native device test. Native navigation/section/alert/camera/share styling is system-owned and intentionally not pixel-matched by Linux/Noto renders.

Photos: the app source implements successful thumbnails, captions, ordering/removal and six-selection limits; FigCraft includes empty/loading/failure/boundary states but no successful real-image rendering. OS-owned dialogs and all possible storage/export failures are represented by boundary/representative states, not an exhaustive screenshot matrix.

## Critical qualifications by state

- **05:** Long content is explicitly scrollable. Synthetic filled specimen, not a fresh empty form or arbitrary text editor.
- **06:** Review beginning; both options continue in the scroll content. State 21 makes the two-option comparison visible.
- **08:** No choice/channel is preselected. Disabled Save note has an explanation. Input controls link to a clearly synthetic filled preset, not live data entry.
- **10:** PDF/JSON/image action intent. The no-photo sample explains why image sharing is absent. Actual renderer/system sharing not exercised.
- **14:** Retry preserves existing records. Prototype navigation demonstrates a successful outcome, not actual storage recovery.
- **15:** No real customer photo imported or fabricated. The code contains the selected-thumbnail/caption/reorder row; a successful-image pixel specimen is not provided.
- **16:** Preset loading state, not a timed provider simulation. Actual cancel/race behavior is covered in portable/core tests and authored native tests separately.
- **18:** Explicit boundary card for camera, Photos, Files, system share sheet and OS-owned dialogs; not a fabricated OS screenshot.
- **19:** Fictional phone reply. A linked preset does not prove a customer decision, identity, persistent save or UIKit picker behavior.
- **20:** One synthetic operator note tied to version 1. Append/correction means a new note, not rewrite.
- **21:** Static scrolled comparison shows both synthetic quoted choices. Actual freeze validation is native source/core behavior.
- **22:** Representative amount/save error with retained editing buffer. Native alert geometry and all failure messages are system/runtime scope.
- **25:** Synthetic archived-record specimen. No persistent archive operations were run in FigCraft.
- **26:** Save draft stays in the editor and changes visible save state. Closing the saved specimen returns to the active list.
- **27:** Unsaved edit discard preserves last saved draft and completed photo imports; cancel closes only the overlay.
- **28:** Explicit confirmation before replacing synthetic scope/amount fields. Photos remain untouched.
- **Start similar request:** only original-scope and exclusions wording is reused. Reference/customer, unexpected condition, extra work, amounts, minutes, photos, versions and reply notes are excluded. The new record remains unsaved until the user explicitly saves. Native runtime behavior is authored for QA but not executable on this Linux host.
- **Synthetic workflow comparison:** two fictional cases show the baseline text/photo method beside a ScopeReceipt versioned-choice concept. Step counts are illustrative, elapsed time is not measured, and a toggle displays only a clearly labeled invented operator note. The page includes the next observed-test protocol and keeps paid use/retention as separate evidence gates.
- The separate [scope-change comparison worksheet](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/scope-change-comparison-worksheet.md) is a blank, consent-gated observation record. It does not authorize recruiting or handling customer data.

## Evidence classes

| Check | Result | What it does not establish |
|---|---|---|
| Native ZIP/schema, parents, explicit-scroll containment, destinations, theme routes | Passed, no errors found | Glyph readability, scrolling/presenter behavior or data mutation |
| Font report after fresh reopen | Noto Sans available, 0 missing, 0 embedded files | Same font on recipient machine or exact SF rendering |
| Brand/components companion (December 24) | 4 pages, 863 nodes, 10 sets, 35 components, 16 styles, 31 variables, 6 links, 1 flow; brand, components, masters and 4-screen contact sheet inspected | Presenter playback, native rendering, all 56 states |
| 60 PNG exports and dimensions/fingerprints | Passed | iOS rendering or all possible UI states |
| Contact-sheet visual composition | Reviewed all light/dark states | Full-size readability of every label |
| Selected full-size specimens | Reply start, two-option review, saved editor, component library, enlarged text; earlier representative views retained | Exhaustive pixel/assistive-technology audit |
| Enabled primary token contrast | Light 7.132:1; dark 7.014:1 | Every native semantic color/state, rendered pixel or display |
| Swift package tests / release | See current verification | SwiftUI/UIKit/SwiftData compilation and runtime |
| Native UI test scenarios | Six authored; NOT RUN | Actual picker/menu/keyboard/swipe/focus semantics |

[Native QA runbook](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/validation/native-qa-runbook.md) remains the blocking execution checklist. No release-ready or accessibility-conformance claim.
