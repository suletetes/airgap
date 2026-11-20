# AIRGAP v2 — Technical Baseline, Tasks & Execution Plan

**Status:** Baseline v1.0 · **Date:** 18 November 2026
**Dependencies:** `REQUIREMENTS.md` (what), `DESIGN.md` (how it feels). This file defines how it is built and in what order.

---

## 3. Technical Design Baseline

### 3.1 Architecture

```
Flutter UI (Material 3, branded icons + native splash)
   ↓ Riverpod providers / go_router
TriageRepository ── LocalContextStore ── hashed local history (SharedPreferences)
   ↓ typed MethodChannel bridge (Pigeon contract defined; hand-written impl in use)
Kotlin HybridAiHandler (Dispatchers.IO → result on main)
   ↓
Firebase AI Logic native SDK
   ├── FirebaseAIOnDevice.checkStatus / download → AICore (Gemini Nano 4)
   ├── OnDeviceConfig(ONLY_ON_DEVICE) → private prompt WITH local context
   └── OnDeviceConfig(ONLY_IN_CLOUD) + Tool.googleSearch() → context-free prompt
Firebase: App Check (debug) · Remote Config (compiled defaults fallback)
```

### 3.2 Frontend

- `lib/main.dart`: `WidgetsFlutterBinding`, native splash `preserve()`, `Firebase.initializeApp(DefaultFirebaseOptions.currentPlatform)`, `FirebaseAppCheck.instance.activate(providerAndroid: const AndroidDebugProvider())`, local-context load, Remote Config init, conditional warm-up, splash `remove()`, `ProviderScope`.
- Providers: `bridgeProvider`, `configProvider`, `repositoryProvider`, `modelStatusProvider`, `selectedModeProvider`, `localContextProvider`, `triageControllerProvider`.
- Controllers contain no platform calls; all I/O in repositories.
- Domain: `Verdict`, `HybridResult` (with `effectiveMode`), `InferenceMode`, `InferenceSource`, `TransmittedData`.
- Routes: `/` (home), `/context`, `/diagnostics`. The receipt is a card on Home, and the consent sheet is a modal bottom sheet.

### 3.3 Native bridge decision

**Use Pigeon 30.0.4** (official `flutter.dev` publisher, published 17 Nov 2026) to generate the Dart and Kotlin bridge from a single interface declaration. Choose **platform channels**, not Native Interop: traffic is low-frequency, payloads are small, and Native Interop is preview and strongly recommends Flutter 3.50+.

Constraints: both sides must be generated with the **same Pigeon version**; generated code changes are not treated as breaking, so pin the version and regenerate both sides in one commit. Exceptions use `FlutterError` in Kotlin → `PlatformException` in Dart. `@TaskQueue` not required if handlers dispatch to `Dispatchers.IO` and reply on main.

### 3.4 Data

**Firestore and Anonymous Auth were cut from v1** (scope decision). History is a local, in-memory ring buffer of 20 entries persisted via SharedPreferences: `sha256(input)`, risk, source, effective mode, timestamp. No plaintext input stored anywhere.
Remote Config keys (wired through the MethodChannel into the native request): `cloud_model_name`, `on_device_category`, `prompt_version`, `deep_check_enabled`; `default_mode` is documented but the UI owns the initial mode.

### 3.5 Native dependencies

```kotlin
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("com.google.gms.google-services")
    id("com.google.devtools.ksp")
    id("org.jetbrains.kotlin.plugin.serialization")
}
android { defaultConfig { minSdk = 26; targetSdk = 36 } }
dependencies {
    implementation(platform("com.google.firebase:firebase-bom:35.2.0"))
    implementation("com.google.firebase:firebase-ai")
    implementation("com.google.firebase:firebase-ai-ondevice:16.0.0-beta08")
    implementation("com.google.firebase:firebase-appcheck-debug")
    ksp("com.google.firebase:firebase-ai-ksp-processor:17.0.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:<current>")
}
```

Correct Kotlin construction: `Firebase.ai(backend = GenerativeBackend.googleAI()).generativeModel(modelName = "...", onDeviceConfig = OnDeviceConfig(mode = InferenceMode.PREFER_ON_DEVICE, modelOption = OnDeviceModelOption.PREVIEW_FAST))`. Structured output: `@Serializable @Generable data class ... { companion object }`; schema via `Verdict.firebaseAISchema()`; `model.generateObject(schema, prompt)`; read `response.inferenceSource`.

### 3.6 Security & privacy

App Check enforced in Console; debug token registered but never committed; `google-services.json` is client config; R8 minify; Analytics/Crashlytics disabled; no cleartext traffic; no secrets in repo.

### 3.7 Tooling (verified 18 Nov 2026)

| Purpose | Tool | Version | Decision |
|---|---|---|---|
| Typed Flutter↔Kotlin bridge | `pigeon` | 30.0.4 | **Adopt** — official publisher; type-safe; platform-channel mode |
| Firebase config generation | `flutterfire_cli` | 1.5.0 | **Adopt** — generates `firebase_options.dart` and registers apps |
| E2E / native UI testing | `patrol` + `patrol_cli` | 4.11.0 | **Adopt for judge-path test**; native interactions (airplane mode) required |
| Lint / style | `flutter_lints` | 6.0.0 | Adopted for v1 (clean `flutter analyze`); `very_good_analysis` 11.0.0 deferred to post-freeze |
| Connectivity signal | direct error handling | — | `connectivity_plus` dropped: reports network type, not verified internet; all cloud paths catch errors |
| State / routing | `flutter_riverpod` 3.5.0, `go_router` 16.3.0 | current stable | Adopt |
| Remote Config | `firebase_remote_config` | 7.1.0 | Adopt; ^6.x conflicts with `firebase_core` 5.1.0 |
| Kotlin / KSP | Kotlin 2.3.20 + KSP 2.3.14 | pinned | Kotlin 2.3.14 is not published to configured repos |
| App Check | `providerAndroid: const AndroidDebugProvider()` | firebase_app_check 0.5.2 | Old `androidProvider` API no longer exists |
| Accessibility audit | Android Accessibility Scanner + TalkBack | platform | Adopt; manual pass before video |

## 4. Task Breakdown

| Epic / Task | Pri | Effort | Dependencies | Acceptance criteria |
|---|---|---|---|---|
| **E0 — Foundation** |||||
| Public repo + Apache-2.0 LICENSE + README skeleton | P0 | 0.5 d | — | License visible in About |
| Firebase project, AI Logic enabled, App Check enforced, debug token registered | P0 | 1 d | Device | Console shows enforced; token works |
| `flutterfire configure` → `firebase_options.dart` | P0 | 0.25 d | Firebase project | Both platforms registered |
| **E1 — Bridge (critical path)** |||||
| Scaffold Flutter app; Gradle minSdk 26, BoM 35.2.0, KSP | P0 | 0.5 d | E0 | `flutter pub get`, `assembleDebug` pass |
| Define Pigeon interface; generate Dart + Kotlin | P0 | 0.5 d | Scaffold | Generated files compile on both sides |
| Implement `checkStatus` in Kotlin + status pill | P0 | 1 d | Pigeon | Real device returns AVAILABLE/DOWNLOADABLE/UNAVAILABLE |
| Implement `triage` with `OnDeviceConfig` + `inferenceSource` | P0 | 1.5 d | checkStatus | Verdict returns with source flag |
| KSP `@Generable` schema + `generateObject` | P0 | 1 d | triage | Typed object compiles and parses |
| Four modes + fallback reasons + backoff | P0 | 1 d | generateObject | All four modes demoable with reasons |
| **E2 — Product layer** |||||
| Local-context store + "never transmitted" UI | P0 | 1 d | E1 | CRUD works; cloud prompt excludes context |
| Data-boundary receipt component | P0 | 1 d | E1 | Six fields on every result |
| Consent sheet + deep check grounding | P0 | 1 d | E1 | Cancel = zero network call |
| Diagnostics drawer + error mapping | P1 | 0.5 d | E1 | All error codes named |
| **E3 — Data & config** |||||
| Hashed local history via SharedPreferences | P0 | 0.25 d | E2 | 20-entry cap; no plaintext |
| Remote Config keys wired to native | P0 | 0.5 d | E0 | Model/category/prompt changes reach the native request |
| **E4 — Design & demo** |||||
| Material 3 theme, tokens, seven screens, states | P0 | 2 d | E2 | `DESIGN.md` implemented |
| Accessibility pass (TalkBack, contrast, targets) | P1 | 0.5 d | E4 | WCAG 2.2 AA checklist passes |
| Demo assets + 2:20 video + JUDGES.md + README | P0 | 1.5 d | E4 | Public video ≤3:00; judge path ≤60 s |
| **E5 — Hardening** |||||
| APK build, clean-device sideload, secret scan | P0 | 1 d | E4 | Install works; no secrets found |
| Patrol judge-path E2E test | P1 | 0.5 d | E4 | Demo → verdict → receipt passes on device |
| Submission text + early Devpost submit + verification | P0 | 0.5 d | E5 | Submitted ≥36 h before deadline |

## 5. Timeline, Critical Path, Risks

**Milestones:** M1 bridge proven (Day 2) · M2 core demoable (Day 4) · M3 feature freeze (Day 7) · M4 code lock + video (Day 10) · M5 submitted (Day 11, ≥36 h early).

**Critical path:** E0 → E1 (all) → E2 receipt/context/consent → E4 → E5. No task on this path may slip. If checkStatus is not proven by end of Day 2, delete every other feature and debug the bridge.

**Risks & mitigations:**
| Risk | Mitigation |
|---|---|
| No supported physical device | Borrow/buy immediately; emulator only for unsupported-state shot |
| Pigeon version mismatch | Pin version; regenerate both sides in one commit |
| App Check 403 | Console debug-token registration; JUDGES.md instructions |
| AICore 606/601 | Wi-Fi, wait, reboot; show exact code |
| BUSY / quota | Backoff; text-only; cache results |
| Scope creep | F11–F13 cut; freeze Day 7 |
| Simulated on-device claim | Never simulate `ON_DEVICE` badge |
