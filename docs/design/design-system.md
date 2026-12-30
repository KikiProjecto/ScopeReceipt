# ScopeReceipt design system — single source of truth (code-first)

**Status:** descriptive reference for the implemented system in `App/Design/ReceiptDesign.swift`, the asset catalog and current feature views. Nothing here is aspirational: every token below is verified against source on 2026-12-29. Marketing/branding claims are out of scope for this document; see `docs/research/research-brief.md` for market positioning with its own evidence rules.

## Identity

- **Name:** ScopeReceipt.
- **Concept:** a folded receipt with two quoted choices — the brand mark renders this glyph (`BrandMarkGlyph` template image) on the accent color, rounded to 24% of its size.
- **Tone:** calm proof. The design language deliberately avoids implying approval, selection or verification anywhere in the UI; neutrality is a product requirement, not a style preference.

## Color tokens (asset catalog, light/dark pairs)

| Token | Light | Dark | Use |
|---|---|---|---|
| `AccentColor` | sRGB (0.000, 0.388, 0.369) | (0.388, 0.843, 0.788) | Primary actions, links, quote-choice accents |
| `OnAccentColor` | white (1,1,1) | deep teal (0.000, 0.239, 0.220) | Foreground on accent; contract-checked ≥ 4.5:1 in both modes |
| `WarningColor` | amber-brown (0.541, 0.302, 0.000) | light amber (0.941, 0.706, 0.361) | Photo-attention and fallback notices (high contrast, both modes) |
| `DangerColor` | red (0.702, 0.149, 0.118) | light red (1.000, 0.541, 0.502) | Over-limit counters, destructive emphasis |

Accent-on-accent contrast is asserted by `scripts/check_ui_contracts.py` at ≥ 4.5:1 per asset mode. Any new color must ship with the same contract, not just visual review.

## Semantic surfaces

| Token | Value |
|---|---|
| `cardSurface` | `Color(.secondarySystemGroupedBackground)` |
| `amountSurface` | `Color(.tertiarySystemGroupedBackground)` |
| `hairline` | `Color.primary.opacity(0.08)` |

System materials and semantic colors keep light/dark, Increase Contrast and Reduce Transparency handled by the platform. The bottom bar swaps `.ultraThinMaterial` for a solid surface + hairline under Reduce Transparency (`ReceiptBottomBarStyle`).

## Geometry & spacing

- Card radius 16, inset radius 12, button radius 12; brand mark corner 24% of size.
- Card padding 16; content spacing 12; section spacing 16.
- Control height 44 minimum; primary buttons target 48.

## Typography

Native text styles only (`.headline`, `.subheadline`, `.caption`, `.body`); no custom type family. Display tracking −0.5, title tracking −0.3, body leading +2 (`ReceiptTypography`). Amounts use `.monospacedDigit()`. Dynamic Type is the platform's responsibility — custom views never fix text size, and long text uses `fixedSize(horizontal: false, vertical: true)` so it wraps instead of truncating.

## Motion

`ReceiptMotion`: standard spring (0.4, critically damped), quick (0.3), momentum (0.35, 0.8 damping). Every animated view reads `accessibilityReduceMotion` and resolves to a 0.08s linear fade. Press scaling is 0.985 — perceptible, never bouncy. This is contract-checked in `check_ui_contracts.py`.

## VoiceOver contracts

- Buttons carry `accessibilityIdentifier` plus explicit labels/hints where the visible text alone is ambiguous (photo reorder controls, reply code, version rows).
- Row-level elements (job rows, quote comparison cards, frozen-version rows) read as **one combined element** with a composed spoken label; the check enforces QuoteOptionCard's combined neutral label.
- Decorative strokes and glyph backgrounds are `accessibilityHidden`.
- Status meaning never depends on color alone: `ReceiptStatusBadge` pairs a symbol with text and combines for VoiceOver.

## Component inventory (all in `App/Design/`)

| Component | Contract |
|---|---|
| `ReceiptCardStyle` / `.receiptCard()` | Standard card surface, hairline border, optional emphasized accent border |
| `ReceiptBottomBarStyle` / `.receiptBottomBar()` | Translucent action bar; solid fallback for Reduce Transparency |
| `ReceiptPrimaryButtonStyle` | 48pt, accent fill, OnAccent foreground, explicit pressed/disabled opacity |
| `ReceiptSecondaryButtonStyle` | 44pt, tinted surface + accent hairline, same press behavior |
| `ReceiptInput` | Persistent visible label repeated as the field's VoiceOver label; 44pt min height; live character counter with danger state |
| `QuoteOptionCard` | Neutral comparison card; never implies selection; single VoiceOver element |
| `QuotedAmount` | Label + monospaced-digit amount on inset surface |
| `Notice` | Icon tile + title + detail; combines as one element |
| `ReceiptStatusBadge` | Symbol + text capsule |
| `ReceiptBrandMark` | App-glyph template on accent round-rect; decorative (`accessibilityHidden`) |

## Rules for new UI

1. Add tokens to `ReceiptDesign`, never inline hex/opacity in features.
2. Every interactive element gets an identifier (UI-test contract) and a VoiceOver label or hint where the visible text is not self-sufficient.
3. Composite rows/cards must combine into one accessibility element with a composed label.
4. Any color pair with foreground semantics needs a contrast assertion in `check_ui_contracts.py`.
5. New motion goes through `ReceiptMotion.resolve` — no raw `withAnimation` springs.
6. Extension/rename of any component above requires updating this document and the static checks in the same change.

## Boundaries the design must never cross

No screen, card, badge or export copy may imply that a frozen version, export or operator-recorded note is customer approval, identity verification, delivery proof or legal agreement. The Help copy, PDF limitations section and card neutrality all encode this; keep it that way.
