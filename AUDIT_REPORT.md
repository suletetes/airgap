# AIRGAP — Full Code & Specification Audit

**Date:** 19 November 2026 · **Scope:** every Dart file, Kotlin bridge, Gradle/Android resources, brand assets, tests, and all spec documents.

---

## Verdict

The app builds and passes analysis/tests, but the first audit found a **critical privacy defect** that undermined the product's core claim, plus five functional gaps between the spec and the code. All findings below are fixed and re-verified.

## Critical finding — C-1: local context could reach the cloud

**Before:** `HybridAiHandler.generateMap()` appended local-context items to a single prompt, then created the model with `PREFER_ON_DEVICE`. When the on-device model was unavailable or the request unsupported, the SDK silently fell back to cloud **with the entire prompt, including local context**. That directly contradicted the promise "local-context items are not included in any cloud prompt."

**Fix:** context-safe routing in Kotlin. Local context is appended **only** to prompts executed under `ONLY_ON_DEVICE`. `PREFER_ON_DEVICE` now means: if the model is `AVAILABLE`, execute `ONLY_ON_DEVICE` with context; otherwise execute `ONLY_IN_CLOUD` with a context-free prompt. `PREFER_IN_CLOUD` tries cloud first with a context-free prompt, then falls back to `ONLY_ON_DEVICE` with context. Deep check is always `ONLY_IN_CLOUD` with a context-free prompt. The receipt now reports the **effective** mode, so the routing is visible.

## High findings

| ID | Finding | Fix |
|---|---|---|
| H-1 | Remote Config values were fetched but never used — native read unset `System.getProperty` values | All four keys now pass through the MethodChannel into the native request; `deep_check_enabled` gates the UI; values shown in Diagnostics |
| H-2 | Deep check did not actually enable Google Search grounding | Native now passes `tools = listOf(Tool.googleSearch())` for cloud-only grounded calls |
| H-3 | No retry on `BUSY` / quota errors despite FR-20 | Native maps errors to codes (`BUSY`, `QUOTA`, `UNSUPPORTED`, `AICORE`, `AI_ERROR`); Dart retries `BUSY` with 250/500/1000/2000 ms backoff |
| H-4 | `downloadModel()` existed but no UI could call it; `DOWNLOADABLE` was a dead end | Engine pill now offers a user-initiated download button that refreshes status |
| H-5 | `warmUp()` (FR-11) was never called | Bridge exposes `warmUp`; `main.dart` calls it once when status is `AVAILABLE`, before the splash is removed |

## Medium findings

| ID | Finding | Fix |
|---|---|---|
| M-1 | Pigeon contract did not match the real payload (`verdictJson`, `transmitted`, `effectiveMode`, config args, `warmUp` missing) | `pigeons/hybrid_ai.dart` updated field-for-field |
| M-2 | `deepCheckProvider` declared but unused; `configProvider` unused | `deepCheckProvider` removed; `configProvider` wired into repository and UI |
| M-3 | Specs described Firestore, Anonymous Auth, `/history`, `/about`, `remoteConfigProvider`, `connectivityProvider` that do not exist | SPEC/TASKS.md, DESIGN.md, REQUIREMENTS.md, README.md and JUDGES.md reconciled with the shipped code |
| M-4 | `NormalTheme` used `?android:colorBackground` (white) → flash between splash and Flutter UI | Set to navy `@color/ic_launcher_background` in all four style variants |
| M-5 | `HybridResult.isPrivate` keyed on `requestedMode`, which could be wrong after fallback | Now keyed only on transmitted class + effective source |
| M-6 | `HybridAiHandler` held an unused `Context` | Removed |
| M-7 | Tests covered only JSON parsing and enums (5 tests) | Added routing and privacy-invariant tests — **9/9 pass** |

## Residual / accepted risks

1. **No physical device in this environment.** On-device `inferenceSource` behaviour is verified only by compilation and API bytecode inspection, not runtime. Must be tested on a Pixel 9/10 or Galaxy S25-class device.
2. **No Firebase project.** `google-services.json` and `firebase_options.dart` are placeholders; builds used a structurally valid dummy config that was removed.
3. **`PREFER_*` automatic SDK fallback is intentionally not used for context-bearing requests.** This is deliberate: it makes the privacy invariant enforceable. All four mode strings are still reachable and demonstrated.
4. **Release build with R8 — verified in audit round 2.** `flutter build apk --release` PASSES (39.9 MB). No keep rules were required; `kotlinx.serialization` is compile-time generated.
5. **History screen not shipped.** Hashed history is stored but has no UI; the receipt card is the judge-visible artefact.
6. **Branding generated locally** because the image service failed; assets are deterministic and license-clean, but a designer could refine them.

## Audit round 2 (19 Nov, second pass)

| ID | Finding | Fix |
|---|---|---|
| C2-1 | WCAG non-text contrast: hairline `0x33FFFFFF` measured **1.8:1** over navy, below the 3:1 requirement | Raised to `0x5CFFFFFF` (36% white) — measured **3.3:1** |
| C2-2 | Status bar could render dark icons on a navy window (white flash / unreadable icons) | `statusBarColor` navy + `windowLightStatusBar=false` in light and dark themes |
| C2-3 | Remote Config `default_mode` was fetched but never applied to the initial UI mode | `SelectedModeNotifier.build()` now reads it |
| C2-4 | `ModelStatus.warm` never surfaced | Diagnostics shows warm state |
| C2-5 | `MissingPluginException` produced an opaque error | Mapped to `BRIDGE_MISSING` with a rebuild instruction |
| C2-6 | Release/R8 build never exercised | **PASS** — 39.9 MB release APK built |
| C2-7 | `cupertino_icons` font warning in release build | Added dependency to silence the tree-shaker warning |
| C2-8 | No resource checklist for the user | `todo.md` created with the complete Firebase/device/repo/video checklist |
| C2-9 | Skills not explicitly logged | `SKILLS_LOG.md` created |

All text contrast pairs were measured and pass (15.85:1 primary on background, 8.49:1 secondary on background, 9.74:1 emerald, 7.36:1 azure, 6.77:1 blocked).

## Verification after fixes

| Gate | Result |
|---|---|
| `flutter analyze` | No issues |
| `flutter test` | 9/9 pass |
| `flutter build apk --debug` | PASS (with temporary dummy Firebase config, removed) |
| `flutter build apk --release` | PASS — 39.9 MB, R8 enabled |
| Kotlin compile against Firebase AI 18.2.0 | PASS (including `Tool.googleSearch()`, `OnDeviceExtension.warmUp()`, `generateObject`) |
| Spec/code consistency | Reconciled |
