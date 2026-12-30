# ScopeReceipt source/UI review — December 23, 2026

Stage: **native source and editable design companion; not native-runtime verified**. Source baseline captured at 20:20 Asia/Jakarta and preserved [here](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/ui-review/source-baseline.json). ScopeReceipt has no Git history, so a before/after diff is generated against those exact saved bytes. Afterkeep remains outside the write scope.

## Findings and changes

### December 25 feature and interaction update

- Added **Start similar request** to a request’s current-draft section. It creates a new record with only original-scope and exclusions text copied. Customer identity, job reference, arrival observations, additional work, prices, time estimates, photos, frozen history and operator reply notes remain out of the new draft.
- The editor labels the originating request, lists the cleared data categories and asks the operator to review copied text. The action respects in-progress photo import blocking and does not save implicitly.
- Added a core boundary test, a static source contract and a native UI test scenario. Portable verification can execute the core/static checks; native UI tests remain authored-only on this host.
- Obscura inspection was attempted for the project’s HTML design companion. `file://` navigation is disabled and its SSRF guard rejected both loopback hostnames for a local preview. No browser security setting was changed; the existing saved design artifacts and source were used instead.

| Priority | Finding | Repair | Regression evidence |
|---|---|---|---|
| P1 | New saved jobs could remain hidden under Archived/nonmatching search | Clear filters on dismissal only when the created ID actually exists | Three authored UI cases plus static ordering/guard assertion |
| P1 | Outside reply Cancel could discard changed choice/channel/confirmation or text | Every edited field participates in dirty state; explicit destructive discard; swipe guard | Authored discard/preserve case and static source contract |
| P1 | Input placeholders vanished when filled; constraints/errors were difficult to scan | Shared persistent labels, limits, visible amount error, explicit save state | Static UI contracts and editable field specimens |
| P1 | Reply action was buried below long frozen content | Move version-specific reply provenance/action before the detailed summary | Static source order assertion and light/dark renders |
| P1 | FigCraft bottom Save note disagreed with toolbar-only implementation | Native bottom safe-area Save note with validation explanation; re-check validity in handler | Static contract; authored complete reply/save flow (NOT RUN) |
| P1 | Enabled primary foreground depended on tint/style defaults | One ButtonStyle with explicit light/dark foreground tokens, pressed/disabled feedback, wrapping and 48-point minimum | Calculated enabled token contrast 7.132:1 light / 7.014:1 dark; native pixels not audited |
| P1 | Independent reviewer: all ReceiptInput fields accidentally used vertical input semantics | Default initializer is single-line; opt into vertical only for multiline content | Reviewer finding fixed; source regression assertion |
| P1 | Independent reviewer: disabled Save did not establish pickers started unselected | Authored UI case asserts both initial placeholder values explicitly | Static test-content check; native run still required |
| P2 | Exact-label assertions could fail for combined accessibility elements or an offscreen quoted amount | Find notice/amount with label containment; scroll to the reviewed quote before asserting it | Source-level selector repair, not a runtime pass |
| P2 | Verification/docs still asserted no app scaffold and omitted the working design tool | Current hash-bound implementation verifier and updated docs; retain historical planning file | Current portable/package checks and link audit |

## Ownership and review limits

One bounded independent reviewer completed earlier in this continuation and was closed. No new reviewer or research worker was started. Its two concrete findings were verified and fixed in source. Remaining review/finalization is parent self-review. There is no claim that an independent reviewer approved later documentation or the final bottom-action patch.

FigCraft was saved/reopened; 28 light plus 28 dark states, three adaptive specimens and component library exported. All-mode contact sheets were inspected; selected critical/specimen views were inspected at full size. Structure found zero invalid containment/destinations/cross-theme routes. Those checks do not certify glyph readability of every label, interaction playback, dynamic controls or native accessibility.

## Native gates still open

- SDK typechecking, Swift 6 actor/availability diagnostics, test execution and actual picker accessibility shape.
- Search-active toolbar reachability, confirmation-dialog Cancel targeting, keyboard avoidance and swipe/return behavior.
- Dynamic Type, VoiceOver/Switch Control, RTL, iPad/landscape and Increase Contrast/Reduce Transparency.
- SwiftData save/reload/failure behavior, camera/Files/Photos cancellation, real-image thumbnails/export metadata and memory, PDF glyph/page rendering, system share lifecycle, locked-device and backup/restore.

No customer demand, payments or profitability was established by this review. Stage B remote approvals and commercial distribution are not part of this delivery.

## Final portable verification and source comparison

The final run finished at **2026-12-23T21:40:09.633098+07:00**: 25 Swift Testing tests in five suites, portable release compilation, XcodeGen, Apple-source syntax parsing, seven configuration checks, six static UI contracts, design/artifact checks and the current implementation-package audit passed. All 113 Afterkeep fingerprints remained unchanged. These results do not execute the native unit/UI tests.

- [Hash-bound run receipt](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/build/portable-run.json).
- [Exact before/after diff](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/ui-review/source-changes.diff) and [comparison manifest](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/ui-review/source-diff-summary.json). The saved baseline covers 38 selected files, not the whole original project; files outside it are explicitly labeled unknown-before.
- [Current package audit](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/implementation-verification.json).

Actual FigCraft PNGs were shown using the inline HTML preview/render tools. This is design-artifact delivery, not native rendering or presenter-playback evidence. No code-review graph tool was exposed; source inspection, the completed prior review and tests were used.

## December 24 UI/UX refresh

- **Design system:** shared tokens, spring motion with reduced-motion fallback, typography tracking/leading values, card modifier, translucent bottom bars with Reduce Transparency fallback, secondary button style and brand mark added in `App/Design/ReceiptDesign.swift`.
- **Screens:** Jobs, Request, Draft editor, Review, Frozen version, Outside reply, Help and startup states refreshed with the shared components, cards, tabular amounts, material bars and causal success feedback. All existing static UI contracts and accessibility identifiers are preserved.
- **Branding:** geometric receipt mark, SVG brand mark and rebuilt 1024 px opaque app icon. Accent and on-accent assets are unchanged, so the checked contrast ratios remain.
- **Prototype:** [interactive HTML prototype](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/scopereceipt-design-system.html) passed 37 headless-Chrome flow checks with zero runtime exceptions. These include dialog focus containment, inert background, Escape close, focus restore, and 320 pt max-amount fit. Visual review covered the 393 pt review screen in light and dark, and the 320 pt editor and review screens in dark with long names and maximum amounts. All measured semantic contrast pairs pass 4.5:1 in both themes.
- **FigCraft:** [brand, components and screens companion](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/ScopeReceipt-Design-System.figcraft) refreshed through the FigCraft MCP stdio server. It has four pages, 863 nodes, 10 component sets, 35 components, 75 instances, 16 text styles, 31 variables in two collections, six prototype interactions and one flow (`Jobs to frozen`). Exports are in `docs/design/exports/refresh`; the original 28-state master and 60 PNGs remain unchanged. See the section below for the logo system, component ledger and MCP/resource pass.
- **Still unverified:** native SwiftUI typechecking, iOS rendering, VoiceOver/Dynamic Type, motion playback on device, HTML light 320 pt visual review, 200% text resizing, screen-reader output, and small-size app icon legibility. The gate ledger and coverage ledger are in [design-system.md](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/design/design-system.md).

### Logo, component library, MCP and resource pass (December 24)

- **Logo system:** one folded-receipt symbol with two quoted bars and a vector check; 96 px Light/Dark/Ink symbol masters, 40 px compact tiles, horizontal and stacked lockups, and a reversed lockup. Usage rules: quarter-tile clear space, 24 px minimum symbol, 96 px minimum horizontal wordmark, no rotation/stretch/outline/effects. The existing SVG mark, app icon and SwiftUI `BrandMarkGlyph` geometry stay in use; the app code and assets did not need a new logo patch.
- **Component library:** 12 control families with 26 variants or single controls (buttons, inputs, badges, notices, choice cards, quoted amount, segmented control, checkbox, job row, status bar, bottom bar), plus 11 editable text properties. Board and phone instances override labels without detaching. The four phone frames are Jobs light, Jobs dark, Review light, and Frozen version light.
- **FigCraft MCP:** all 19 tools were invoked on the FigCraft stdio server. The saved companion used `run_command`, `batch`, `create_node`, `set_properties`, `inspect_document`, `get_node`, `select`, `export`, `screenshot`, `open_file`, `save_file`, `inspect_ui`, `list_commands` and `wait_for_changes`. `undo`, `redo`, `pointer`, `key` and `type_text` were tested only in a throwaway headless document: text replacement, undo, redo, click selection and Escape all behaved as returned. The flow was saved and destinations checked in JSON; presenter playback and desktop-app interaction were not run. Only the FigCraft MCP server was exposed in this runtime.
- **Visual fixes in build:** cleared 43 default white container fills before export; fixed the app icon card wrapping; changed the pressed primary master label from "Saving..." to "Add job" and re-exported the components board; rearranged the master library page so the checkbox set no longer overlapped the choice set.
- **Resource access pass:** 501 unique URLs were collected from the installed design references and Apple catalog ledger; 500 distinct addresses were fetched (one duplicate after fragment removal). 467 returned HTTP 200, 30 returned 4xx (25 × 403, 4 × 404, 1 × 401), and 3 had connection errors; 149/165 hosts returned 200. This is a reachability check, not a full content read. Full results and timings are in [resource-access-pass.json](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/evidence/ui-review/resource-access-pass.json).
- **Still unverified for this pass:** presenter playback of the FigCraft flow, desktop-app pointer/key input, font embedding (Noto Sans is a system dependency), and all native iOS runtime/accessibility checks.

### Avery UI/UX review findings (fixed)

- `docs/design/scopereceipt-design-system.html:.seg button` — P1: 36 px segment targets → raised to 44 px; audit finds no control under 44 px.
- `.checkrow input` — P1: 21 × 22 checkbox → 44 × 44 hit area with a 22 px visual box; checked state reviewed in the reply screenshot.
- `#components .btn` — P1: three specimen buttons had no action → static display elements plus a note that links to the working prototype; audit finds 0 dead buttons.
- `.field input:focus` — P1: `outline: 0` hid the focus ring → explicit 3 px accent ring; verified as `solid 3px` with Chrome focus emulation.
- Phone typography — P1: 5–6 text sizes per screen → 20 / 15 / 13 / 12 scale; audit shows 3 sizes in empty/dialog states and 4 with populated job rows.
- `#components .grid` — P2: 3 + 1 card layout at 1200 px → two columns, 2 × 2; hover states added to buttons.
- Badges, search, notice tile, FigCraft Jobs frames — P2: Unicode glyphs used as status and icon art → text-only badges, inline SVG search icon, `i` notice tile, FigCraft badge/search text cleaned.
- Accepted exception: brand specimen pages and FigCraft frames keep the full type ramp for reference; SwiftUI keeps Dynamic Type roles.

### Avery Apple platform review (December 24)

- `App/Features/JobsView.swift`, `JobDetailView.swift`, `PhotoPreview.swift` — P1: raw `.orange` text/icon tint measured 1.97:1–2.20:1 on light grouped backgrounds → dynamic `WarningColor` asset (`#8A4D00` light / `#F0B45C` dark), 5.99:1–9.23:1.
- `App/Design/ReceiptDesign.swift`, `JobEditorView.swift` — P1: raw `.red` footnote text measured 3.18:1–3.55:1 in light → dynamic `DangerColor` asset (`#B3261E` light / `#FF8A80` dark), 5.86:1–7.45:1.
- `App/Design/ReceiptDesign.swift` — P2: brand mark used SF Symbol `doc.text.fill` while claiming to match the app icon → custom `BrandMarkGlyph` template image asset (1x/2x/3x) with the folded receipt, two bars and check geometry; light/dark tile preview inspected.
- The full 447-URL catalog mapping, 136-companion inventory ledger (122 absent locally), missing canonical guide gaps and unverified native limits are in [apple-platform-review.md](/home/kiki/Developments/appleDev/IOS/ScopeReceipt/docs/reviews/apple-platform-review.md). The live access pass tested the combined reference URL list on December 24; see the resource pass section above and `evidence/ui-review/resource-access-pass.json`.

### Avery skills applied (December 24)

- Read the three entrypoints in `~/.agents/skills/`: `avery-design-system`, `avery-design-absolute-rules`, `avery-uiux`. Their cached copies say linked references may be absent, so I read the installed references: `gates.md` (G0–G7), `code-design.md`, `design-routing.md`, `skillset-integration.md`, `resource-selection.md`, `DESIGN-ANALYSIS.md`. The canonical `design-workflow/README.md` and three foundation entrypoints are still missing.
- **Token consistency finding (P2, fixed):** `docs/design/scopereceipt-design-system.html` light `--warn` was `#8A5200`, while the native `WarningColor` asset and design-system doc use `#8A4D00` → aligned HTML to `#8A4D00`; reran 37 headless-Chrome flow checks and the UI audit (exit 0, zero exceptions). New HTML hash prefix `89fc81ded0a101a2`.
- **Evidence finding (P2, fixed):** `docs/design/design-system.md` listed the old `ReceiptDesign` hash `ba04108b64f75c3a` and no warning contrast pairs → updated to `54745566b2de1856`, added Warning/Danger contrast rows, updated HTML hash and added brand-glyph evidence.
- Static checks against `avery-uiux`: 44 pt minimum targets, 8 pt spacing rhythm, one accent plus semantic warning/danger tokens, pressed/disabled/empty/loading/error states, tabular amounts, reduced-motion fallback. Justified exception: native SwiftUI keeps platform Dynamic Type roles instead of a fixed four-size cap. Native runtime and device checks stay unverified.
- No new independent reviewer was started for this audit; it is self-review.
