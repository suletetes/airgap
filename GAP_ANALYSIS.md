# AIRGAP v2 — Cross-Document Gap Analysis, Decisions & Tooling

**Date:** 18 November 2026 · **Scope:** adversarial review of `REQUIREMENTS.md`, `DESIGN.md`, `TASKS.md` + primary-source and tooling verification.

---

## 1. Method

Each document was checked for: internal contradictions, missing acceptance tests, contradictions with verified Firebase/Devpost primary sources, scope-vs-capacity fit, and unowned decisions. Tooling was verified against pub.dev package pages on 18 Nov 2026. Findings are resolved inline below; nothing is left as "consider".

## 2. Findings by document

### REQUIREMENTS.md

| # | Gap / issue | Severity | Resolution applied |
|---|---|---|---|
| R1 | FR-01 caps input at 4,000 tokens, but `countTokens` is **not supported for hybrid** — the app cannot know exact token count | High | Add **FR-23**: client-side conservative estimate (characters ÷ 4); if estimate exceeds 3,600, force `ONLY_IN_CLOUD` with visible reason "exceeds on-device limit" |
| R2 | Tools/chat requests do not fall back from on-device and must use cloud | High | Add **FR-24**: any request requiring tools, grounding, multi-turn, >1 image or audio/PDF forces `ONLY_IN_CLOUD` before dispatch |
| R3 | Remote Config fetch may fail; no fail-safe defined | Medium | Add **FR-25**: ship compiled defaults; on fetch failure use defaults and log reason in diagnostics |
| R4 | `connectivity_plus` reports network *type*, not verified internet | Medium | Add **FR-26**: connectivity is a hint only; every cloud path must catch timeouts/errors regardless of reported connectivity |
| R5 | "Never transmitted" is used absolutely; other SDKs could phone home | High | Replace with precise wording in UI: **"Local-context items are not included in any cloud prompt."** NFR already disables Analytics/Crashlytics; acceptance test = network capture |
| R6 | No acceptance test for the privacy claim itself | High | Add metric + test: capture network during Private mode; zero AI/cloud requests permitted |
| R7 | Persona P2 (scam SMS) conflicts with boundary-first positioning | Medium | Persona stays; all artefacts must open with the boundary, not the scam (see DESIGN decision) |
| R8 | Success metrics lack a judge-path timing metric | Low | Add: fresh-device judge path ≤60 s from install to first receipt |

### DESIGN.md

| # | Gap / issue | Severity | Resolution applied |
|---|---|---|---|
| D1 | Contrast ratios stated as targets but never verified | High | Make verification a P0 gate: run a contrast checker on every token pair before video recording; record results in README |
| D2 | TASKS says "seven screens" but DESIGN defines 7 routes **plus 2 sheets** | Low | Standardise: **7 screens + 2 sheets** (`ConsentSheet`, `DiagnosticsSheet`) |
| D3 | Token file required by "no hard-coded hex" but absent from task list | Medium | Add task E4a: `lib/design/app_tokens.dart` with all colour/type/spacing tokens |
| D4 | No design for `PlatformException` / Pigeon error rendering | Medium | Add a `DiagnosticsRow` variant for bridge errors with code + native message |
| D5 | Reduced-motion support has no test | Low | Add accessibility checklist item: OS reduced-motion on → no transitions |
| D6 | DEMO buttons could be mistaken for real analysis | Medium | Add decision: DEMO buttons visually separated and labelled "SAMPLE DATA — not a real message" |
| D7 | "Largest text on card = transmitted class" may conflict with verdict readability | Low | Keep; risk is minor and the impact claim is the differentiator |

### TASKS.md

| # | Gap / issue | Severity | Resolution applied |
|---|---|---|---|
| T1 | **Effort total ≈18 person-days against a 12-day calendar** — the plan does not fit | Critical | Cut list below |
| T2 | No task for acquiring a physical supported device | Critical | Add **E0a (P0, Day 0)**: secure Pixel 9/10 or Galaxy S25-class device with locked bootloader; everything else blocked |
| T3 | Sprint 3 quota window absent from task list | Medium | Add calendar item: **25 Nov 19:00 WAT** request if needed |
| T4 | Pigeon version pin / regeneration not tasked | High | Add **E1a**: pin `pigeon: 30.0.4`, declare interface, regenerate both sides in one commit |
| T5 | No fallback if Pigeon codegen fails | Medium | Add contingency: hand-written MethodChannel with identical method names; same acceptance criteria |
| T6 | Firestore + Auth add ~1 day and security-rule risk for optional value | High | **Decision: drop Firestore and Anonymous Auth from v1.** Use local hashed history only. Keeps App Check + Remote Config (required/encouraged) |
| T7 | No explicit "no code exists yet" gate | Critical | Add to Phase 5: the only valid next artefact is the bridge; documents are complete |

### Revised capacity after cuts

| Cut / change | Days saved |
|---|---:|
| Drop Firestore + Anonymous Auth + security rules | 1.0 |
| Drop Patrol E2E (manual judge-path run instead) | 0.5 |
| Merge `checkStatus` + `triage` into one 2-day block | 0.5 |
| Reduce design implementation to 1.5 d with token file included | 0.5 |
| Video 1.0 d instead of 1.5 d | 0.5 |
| **New P0 total** | **≈13.25 d** — still tight; requires daily 8+ h focus and no rework |

**Kill criteria:** if the bridge is not solid by end of Day 2, cut diagnostics, history and all design polish. If no device by Day 1, escalate immediately — the submission's core claim cannot be proven.

## 3. Consolidated Decision Log

| Decision | Chosen | Rejected | Rationale |
|---|---|---|---|
| Bridge implementation | Pigeon 30.0.4, platform-channel mode | Hand-written MethodChannel; Native Interop | Type-safe, official publisher; Native Interop is preview, needs Flutter 3.50+ |
| On-device model selection | `OnDeviceModelOption.PREVIEW_FAST` via AICore | `gemini-nano-banana-2.1` | Nano Banana is a billable cloud image model, not on-device |
| Structured output | KSP `@Generable` + `firebaseAISchema()` | `generateObject(String jsonSchema, ...)` | Manual schemas are cloud-only per docs |
| Conversation model | Single-turn | Chat UI | On-device chat does not fall back |
| Data layer | Local hashed history only | Firestore + Auth | Saves 1 day and removes rule/privacy risk |
| Connectivity | Hint only, catch real errors | Trust `connectivity_plus` | Plugin docs explicitly warn connection type ≠ internet |
| Privacy wording | "Context not included in cloud prompts" | "Nothing ever leaves the device" | Defensible against telemetry scrutiny |
| Video | Public YouTube | Unlisted | Rules require publicly visible |
| Device proof | Real supported hardware | Simulated badge | No rule permits simulation; §11 deception risk |
| Lint baseline | `very_good_analysis` 11.0.0 | Default Flutter lints | Stricter, formatter-aware |

## 4. Best-Tool Research (verified 18 Nov 2026)

| Tool | Version | Verdict |
|---|---|---|
| **Pigeon** (`flutter.dev`) | 30.0.4 | **Adopt.** Generates typed Dart + Kotlin bridge; supports `@async` and `FlutterError` → `PlatformException`. Constraint: both sides generated with the same version; generated code changes are common. Use platform channels, not Native Interop |
| **flutterfire_cli** (Invertase) | 1.5.0 | **Adopt.** Generates `firebase_options.dart` and registers apps; avoids hand-written config |
| **very_good_analysis** (VGV) | 11.0.0 | **Adopt.** Strict lint set with formatter integration; raises code-quality floor |
| **patrol** (LeanCode) | 4.11.0 | **Adopt only if capacity allows.** Excellent native-interaction E2E (airplane mode, home button); requires `patrol_cli` and native setup — cut from v1 critical path |
| **connectivity_plus** | 7.3.2 | **Adopt with caveat.** Network type only; never use as proof of internet; requires AGP ≥8.12.1, Gradle ≥8.13 |
| **Android Accessibility Scanner + TalkBack** | platform | **Adopt.** Manual WCAG pass before video |
| `firebase_ai` Flutter plugin | 5.2.0 | **Do not use for hybrid.** No on-device API; may remain declared for optional cloud-only calls |
| `gemini_nano_android` | 1.3.0 | **Reject.** Unverified publisher; not Firebase AI Logic; cloud fallback is placeholder code |

## 5. Top 5 Risks After Resolution

1. No supported physical device by Day 1.
2. Pigeon/KSP native build failure on the critical path.
3. Effort still ≈13.25 d vs 12 d — no slack.
4. Judge pattern-matches "scam detector" despite boundary-first framing.
5. Privacy claim overstated in artefacts.

## 6. Implementation verification (18 Nov 2026, local toolchain)

Flutter 3.44.2 / Dart 3.12.2, AGP 9.0.1, Kotlin 2.3.20, KSP 2.3.14.

| Check | Result | Note |
|---|---|---|
| `flutter pub get` | PASS | `firebase_remote_config` must be **^7.1.0** to match `firebase_core ^5.1.0`; ^6.x conflicts |
| `flutter analyze` | PASS | Zero issues after fixes |
| `flutter test` | PASS | 5/5 unit tests |
| Kotlin plugin resolution | PASS | Kotlin 2.3.14 is NOT published; keep 2.3.20 with KSP 2.3.14 |
| Firebase App Check API | Corrected | v0.5.2 uses `providerAndroid: const AndroidDebugProvider()`, not `androidProvider: AndroidProvider.debug` |
| Native `firebase-ai` dependency | Corrected | Must be declared explicitly; BoM alone does not add it |

**Native API corrections (verified by inspecting `firebase-ai-18.2.0.aar` bytecode):**
- `GenerativeBackend` and `PublicPreviewAPI` live in `com.google.firebase.ai.type`, not `com.google.firebase.ai`.
- `InferenceMode`, `InferenceSource`, and `OnDeviceModelStatus` are **value classes with companion constants**, not Kotlin enums — they have no `.name` or `valueOf`. Use `toString()` and an explicit `when` mapping.
- Grounding URLs come from `GroundingMetadata.groundingChunks[].web.uri` (`groundingAttributions` does not exist).
- `GenerateObjectResponse.getObject()` is valid; `response.response.inferenceSource` is the audit field.
- `com.google.firebase:firebase-ai` must be declared explicitly even with the BoM.
- `flutter build apk --debug` PASSES after these fixes (with a structurally valid dummy `google-services.json`, since removed).

**Remaining human-gated items:** real Firebase project config (`flutterfire configure`), debug token registration, a supported physical device, and on-device runtime verification of `inferenceSource`.

## 7. Recommendation

The documents are now internally consistent and grounded. **Stop authoring. Start building.** The next artefact is the Pigeon interface file and the Kotlin `checkStatus` implementation on a real device. All later work is contingent on that gate passing.
