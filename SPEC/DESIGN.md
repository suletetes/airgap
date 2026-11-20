# AIRGAP v2 — Experience & Visual Design Specification

**Status:** Baseline v1.0 · **Date:** 18 November 2026
**Skills applied:** Information Architecture, Interaction Design, Visual Design, Motion Design, Accessibility (WCAG 2.2 AA), Design Tokens, Component-Driven Design, Material 3 adaptation.

---

## 2.1 UX & Information Architecture

**Primary flow:** Home → (Demo or paste) → Triage → Receipt card → optional Consent → Deep check → Receipt → Diagnostics.

**Secondary flows:** Local-context management · model download · unsupported-device explanation · consent sheet · diagnostics.

**Sitemap (implemented):** `/` (Home + receipt card) · `/context` · `/diagnostics` · Consent bottom sheet.
**Not implemented in v1:** `/history`, `/about` screens — hashed history is stored locally but has no dedicated UI.

**Interaction patterns:**
- One primary action per screen.
- Segmented mode control with four explicit choices and one-line explanations.
- Every status uses **badge + text + icon** — never colour alone.
- Bottom sheets for consent and diagnostics; no modal interruption of the verdict flow.
- Deterministic progress labels ("Checking on-device model…") instead of bare spinners.
- The transmitted-data row is the largest text on the receipt card because it carries the impact claim.

**States:** empty (no input/context), loading (status check, generation, download), success (verdict + receipt), degraded (cached/fallback), error (blocked, 403, BUSY, 601/606), unsupported (explicit and non-faked).

**Accessibility (WCAG 2.2 AA minimum):**
- Semantic label on every control; TalkBack traversal order = visual order.
- 48 dp minimum touch targets; dynamic type supported up to 200%.
- Contrast ≥4.5:1 body text, ≥3:1 UI components; verify with a contrast checker at implementation.
- Status conveyed by text and icon, not colour; reduced-motion respected.
- Errors announced via `Semantics(liveRegion: true)`.

## 2.2 Visual & UI Design Direction

**Philosophy: calm instrument.** A trusted measurement device, not a chat toy. High signal, dense but breathable, no decoration for its own sake. Dark-first.

| Token | Value | Use |
|---|---|---|
| Background | `#0B1220` | App canvas |
| Surface | `#121C2E` | Cards, sheets |
| Surface elevated | `#1B2942` | Dialogs, menus |
| On-device | `#34D399` | Trusted enclave |
| In-cloud | `#60A5FA` | Cloud engine |
| Cached / fallback | `#FBBF24` | Degraded state |
| Blocked / error | `#F87171` | Failure state |
| Primary text | `#E6EDF3` | Body |
| Secondary text | `#9FB0C9` | Metadata |

Contrast targets are design intent, not verified claims; implementers must run a contrast checker.

**Typography:** Display 28/34 semibold · Headline 22/28 · Title 18/24 · Body 16/24 · Label 14/20 · Caption 12/16. System stack (Roboto / platform default). Tabular numerals for latency and confidence.

**Spacing:** 4 dp grid; steps 8/12/16/24/32; card padding 16; receipt row gap 12.

**Elevation:** L0 canvas · L1 surface · L2 card · L3 sheet. Soft shadows, 1 px hairline separators at low opacity.

**Motion:** 200 ms standard, 300 ms emphasis, easeOutCubic; source badge cross-fade; no looping animation during generation; reduced-motion disables transitions.

**Dark/light:** dark-first with semantic light mapping; system-follow default plus manual override.

## 2.3 Key Screens & States

**Home.** Top: engine pill (status + model) and title. Middle: large input field, DEMO buttons (scam / legitimate). Bottom: mode segmented control, Local Context summary chip. CTA: "Triage". Micro-interactions: DEMO fills input with a short typewriter effect; Triage CTA becomes a labelled progress row.

**Verdict / Receipt card.** Risk badge + confidence. Plain-language reason and next action. Divider. Receipt block with six labelled rows: source, mode, model, latency, transmitted class, reason. Emerald for on-device, blue for cloud. Transmitted class is visually dominant. Actions: "Deep check", "Diagnostics".

**Local Context.** List of known senders, couriers, prior reports, prior verdicts; each row has a "never transmitted" lock icon. Add/remove via bottom sheet. Empty state explains why this list makes on-device necessary.

**Consent sheet.** Plain language: "Deep check sends the message text to Google's cloud model for fresh threat intelligence. Local context is not sent." Buttons: Cancel / Confirm; no pre-checked default.

**Diagnostics.** Monospace rows: status, requested mode, effective source, reason, latency, model, error codes, App Check state, token-registration hint. Expandable raw error panel.

**History (deferred UI).** Hashed entries are persisted locally but no History screen ships in v1; the receipt card is the judge-visible artefact.

**About / Privacy.** Privacy model, hybrid explanation, what is and is not transmitted, hash caveat, links.

## 2.4 Design System Notes

Use **Material 3** as the component foundation with custom semantic tokens layered above it.

Core reusable components: `EnginePill`, `SourceBadge`, `ReceiptCard`, `ReceiptRow`, `ContextChip`, `ModeSegmented`, `ConsentSheet`, `DiagnosticsRow`, `StateView` (empty/loading/error), `DemoButton`.

All components accept a `SemanticTone` enum so colour never carries meaning alone. Tokens live in one `AppTokens` file; no hard-coded hex values in widgets.

## 2.5 Explicit Design Decisions

| Decision | Rationale |
|---|---|
| Dark-first | Instrument aesthetic; on-device emerald reads as "trusted" against dark canvas |
| Receipt as hero | Directly evidences Impact and Idea criteria without requiring a live install |
| No chat UI | On-device is single-turn only; chat would be technically false advertising |
| Text + icon + colour | WCAG 2.2 AA compliance and judge clarity |
| One primary action | Protects the 20-second time-to-value goal |
