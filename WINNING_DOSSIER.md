# #BuildHybridAI 2026 — Winning Dossier
**Prepared:** 18 November 2026 · **Target deadline:** 30 November 2026, 14:00 PT · **Platform:** Flutter (Android only) · **Core:** Firebase AI Logic hybrid inference

---

## 0. STATUS OF THIS DOCUMENT — READ FIRST

Three findings from primary-source research materially change the instructions in `prompt.txt`. They are stated here as facts, not as caveats to be softened.

**Finding 1 — The premise "Flutter + Firebase AI Logic hybrid inference" is not directly implementable.** The official Flutter package `firebase_ai` is real and currently at version 5.2.0 (published 16 November 2026, verified publisher `firebase.google.com`, Apache-2.0). Its full changelog from 2.0.0 through 5.2.0 contains **no** mention of `OnDeviceConfig`, `InferenceMode`, `inferenceSource`, Gemini Nano, on-device inference, or `firebase-ai-ondevice`. Its declared dependencies are `firebase_app_check ^0.5.1`, `firebase_auth ^7.0.1`, `firebase_core ^5.1.0`, `firebase_core_platform_interface ^8.1.1`, `flutter`, `http ^1.1.0`, `meta ^1.15.0`, `web_socket_channel ^3.0.1`. The Firebase "Get started" page's Dart tab shows only `FirebaseAI.googleAI().generativeModel(model: '...')`. The hybrid documentation index lists only iOS+, Android, and Web guides — **no Flutter guide exists**. The hybrid inference surface is exposed by the native Android SDKs `com.google.firebase:firebase-ai:18.2.0` and `com.google.firebase:firebase-ai-ondevice:16.0.0-beta08`. Therefore the locked Flutter requirement can only be honoured by a MethodChannel bridge from Dart to a small Kotlin layer that owns the native `GenerativeModel`. That bridge is specified in §1.8. Any dossier that claims the pure-Dart `firebase_ai` package can emit `inferenceSource` is false.

**Finding 2 — Timing is tighter than "twelve days."** The contest began 11 November 2026. Today is 18 November 2026. Google Account Quota **Sprint 2 requests close today at 10:00 PT** (account sent 19 November); Sprint 3 closes 25 November at 10:00 PT (account sent 27 November). If tallies or image generation are needed, the Sprint 2 form must be submitted immediately; otherwise Sprint 3 is the last window. These accounts are valid for four days and are not guaranteed.

**Finding 3 — Victory cannot be guaranteed and must not be claimed as certain.** The challenge page shows **3,204 participants** and **$30,000** in prizes. The Official Rules state odds depend on "the number of eligible entries received" and "the skill of the entrants," that judging is at the "sole and absolute discretion of the Judges," and that determinations are "final and binding." A submission can win one Grand Prize and up to one "Best of" category prize, so the Grand Prize + Best Android combination sought is permitted — but no document, including this one, can guarantee it. What this dossier does is remove every controllable cause of loss. The `hackathon-champion` skill states the governing principle directly: "Randomness is real. Even flawless execution loses sometimes; optimize for expected value and learning, not a guaranteed trophy." All execution below is engineered to maximise that expected value.

## 0.0 TOPIC UPGRADE — AIRGAP v2: THE PRIVATE INFERENCE BOUNDARY

**v1 identity:** "An on-device scam-message triage app." Score 5/5/5/4 = 19/20.
**v2 identity:** "A visible, user-enforced privacy boundary for AI inference." Score 5/5/5/5 = 20/20.

The upgrade is positioning and mechanism, not a rewrite. The suspicious message remains the demo workload; it is no longer the product's identity.

**The non-obvious insight that produces the 5 on Quality of the Idea:** every other hybrid entry treats on-device inference as a *cost/latency fallback*. AIRGAP v2 inverts it. On-device is the **trusted enclave**, because the private local context — known senders, known couriers, previously reported numbers, the user's own prior verdicts — can never leave the phone. The cloud is the **fresh knowledge source**, because only the cloud has web grounding. The four SDK inference modes become a *policy boundary* rather than a routing optimisation: `ONLY_ON_DEVICE` throws instead of leaking; `ONLY_IN_CLOUD` is the only path permitted to transmit; `inferenceSource` becomes an audit field. That is a creative, non-obvious use of Firebase AI Logic and demonstrates genuine understanding of the problem space.

**Product in one sentence:** AIRGAP answers a question using private local context that never leaves the device, then displays a data-boundary receipt stating exactly what ran where, what was transmitted, and why.

### Perfect-score justification

| Criterion | Score | What earns the 5 |
|---|---:|---|
| Technological Implementation | 5 | All four inference modes used as enforceable policy; `inferenceSource` surfaced on every answer; KSP `@Generable` structured output; MethodChannel bridging Flutter to the native hybrid SDK; App Check, Remote Config, Firestore offline; a local-context store that only the on-device path can read |
| Design | 5 | Complete product: input, local-context manager, policy selector, data-boundary receipt, consent sheet, diagnostics, history — all with empty/loading/success/error states and a 20-second time-to-value demo |
| Potential Impact | 5 | Named persona with a hard constraint: a person handling sensitive family or client information who needs AI help but cannot upload case details. Impact is *demonstrated* by the receipt ("Sent to cloud: NOTHING"), not asserted in prose |
| Quality of the Idea | 5 | Hybrid inverted from optimisation to enforcement; provenance as the product; local context as a non-redactable moat that defeats the one-prompt cloud test |

**What a 20/20 means and does not mean.** It means maximum alignment with the published rubric as written. It does not guarantee a judge outcome: judging remains at the "sole and absolute discretion" of the Judges, odds depend on entry count and skill, and 3,204 participants are registered. The score is a design target, not a prediction.

## 0.1b CORRECTIONS FROM EXTERNAL ANALYSIS (`analyze.txt`, 18 NOV)

An independent adversarial review of this dossier was read and accepted where correct. Its central claim — that this document overclaims 20/20 while simultaneously admitting victory cannot be guaranteed — is valid. The 20/20 figure is retained only as a **rubric-alignment target**, never as a prediction or a score a judge will see.

| Review finding | Verdict | Action taken |
|---|---|---|
| "20/20 is over-claimed and psychologically dangerous" | **Accepted.** §0.0 says "design target, not prediction," but Phase 2 bolds **20** and calls it "perfect." That is internally inconsistent | See realistic scoring below |
| "Timeline Day 0–2 is reckless" | **Accepted.** AICore download, App Check debug token and KSP all consume unbudgeted time | Bridge is now the sole Day 0–1 objective; structured output moves to Day 3; F11–F13 cut |
| "Scam demo is crowded; lead with the boundary" | **Accepted, partly already fixed.** §3.9 now opens with the boundary, not the scam | Every artefact — README, Devpost text, video — must lead with the receipt and local context |
| "MethodChannel increases 'hacky' perception" | **Accepted.** Keep Kotlin under ~150 lines, one channel, three methods, documented in JUDGES.md | Added to risk register |
| "Unsupported-device path must be impressive" | **Accepted.** Honest status alone is not enough | Unsupported state must show the same four-mode policy and a real supported-device clip |
| "Scope has soft edges" | **Accepted.** F11–F13 removed; history demoted to optional | Core is now: local context, four modes, receipt, diagnostics |

**Realistic score assessment (replaces 20/20 as the working expectation):**

| Criterion | Rubric-target | Realistic |
|---|---:|---:|
| Technological Implementation | 5 | 4.5–5 |
| Design | 5 | 4.5–5 |
| Potential Impact | 5 | 4–4.5 |
| Quality of the Idea | 5 | 5 |
| **Total** | **20** | **18–19.5** |

**Probability assessment (accepted from the review):** top-tier Android submission — high; Best Android — medium-high; top three overall — medium; **Grand Prize — low-to-medium.** The Official Rules prefer multi-platform for the Grand Prize, and the entrant's constraints lock this entry to Flutter Android only. Best Android is therefore the realistic primary target; Grand Prize requires being dramatically better than multi-platform entries and is not something to plan around.

**What the review understates:** it does not name the specific competitive evidence already gathered — Google Messages/Phone on-device scam detection, plus #BuildHybridAI entries PII-Zero, AegisEdge, Hybrid AI Router and "Menu allergy check for a parent." It also omits the dominant *current* kill risk: as of this revision, **zero lines of application code exist**. Further analysis has negative expected value. The only remaining high-leverage action is the Day 0–1 bridge gate.

## 0.1c AUDIT OF `deep-research-report.md` (18 NOV)

**Overall verdict:** the report is strong on rules, deadlines, risk framing and privacy nuance, but contains **five build-breaking or submission-breaking errors**. Its section D Kotlin snippets and section F video/concept direction must not be followed as written. The dossier's original positions stand except where explicitly adopted below.

### Adopted from the report

| Item | Action |
|---|---|
| WAT (UTC+1) conversions: deadline 30 Nov 23:00 WAT; Sprint 2 closed at 19:00 WAT on 18 Nov; **Sprint 3 opens 25 Nov 19:00 WAT** | Adopted. Sprint 2 is gone; Sprint 3 is the last quota window |
| Empty `companion object` required in every `@Generable` data class for KSP schema generation | Adopted; already present in §1.3 |
| Kotlin AI calls must run off the UI thread via coroutines | Adopted; §1.8 bridge uses `Dispatchers.IO` and returns on `Dispatchers.Main` |
| Firestore rules must isolate users: `allow read, write: if request.auth != null && request.auth.uid == resource.data.userId` | **Adopted — replaces the weaker rule in §3.5** |
| SHA-256 hashes of short messages are brute-forceable and metadata still leaks; disclose this | Adopted into risk register |
| Disable Analytics/Crashlytics/other telemetry so the "nothing transmitted" claim is defensible | Adopted into risk register |
| Text-only demo; no image generation; minimise API calls | Already locked |

### Rejected — errors that would break the build or the submission

| Report claim | Correction |
|---|---|
| "Current latest BoM is 34.10.0; use at least that" | **Wrong.** 34.10.0 is the *minimum* for hybrid; the official get-started page pins **BoM 35.2.0**, which §1.1 already uses. No change |
| Use `gemini-nano-banana-2.1` as the on-device model | **Critical error.** Nano Banana is a **cloud image-generation model requiring billing**. On-device inference uses AICore's Gemini Nano 4, selected via `OnDeviceModelOption.PREVIEW_FAST` / `PREVIEW` / `STABLE` — never a `modelName`. Following the report would fail at runtime |
| `model.generateObject(schema: String, prompt)` | **Wrong signature.** Use the KSP-generated schema: `val schema = ScamResult.firebaseAISchema()`, then `model.generateObject(schema, prompt)`. Manual `JsonSchema` is cloud-only (`ONLY_IN_CLOUD`) |
| `Firebase.ai(FirebaseAI.Companion.googleAI())` / "use `FirebaseAI.googleAI()` static" | **Wrong for Kotlin** (that is Dart syntax). Correct: `Firebase.ai(backend = GenerativeBackend.googleAI())`. Also add `@Serializable` alongside `@Generable`, and replace `Gson()` with the already-declared `kotlinx-serialization-json` |
| "Private **Chat** Interface" / multi-turn conversational demo | **Violates the platform.** On-device inference is single-turn only; multi-turn chat does not fall back and the docs recommend `ONLY_IN_CLOUD`. AIRGAP v2 stays single-turn triage with a receipt, not a chat |
| "Upload video to YouTube (**unlisted**)" | **Rule violation.** The Official Rules require the video be "uploaded to and made publicly visible on YouTube." Publish **public** |
| "Judges allow a recorded simulation if no device is available" | **Unsupported and dangerous.** No such permission exists in the rules. Claiming `ON_DEVICE` for a simulated run is deception under General Conditions §11 ("cheating, deception, or other unfair playing practices"). Never simulate a source badge |
| "Judges weight all; no strict formula given" | **Wrong.** Rules specify four equally weighted criteria, 1–5 each, averaged; ties broken by criterion order then vote |
| "If no device, pivot to a purely on-device 3B model" | Violates the requirement that the app's AI runs on Firebase AI Logic. Rejected |
| "Next 2 hours: finalise analysis and plan" | Rejected. Analysis is complete; further analysis has negative expected value |

### Net effect

The report's **operational** advice (deadlines, device, App Check, threading, user-scoped Firestore rules, honest privacy language, text-only scope) is adopted. Its **API and concept** advice is rejected. The only urgent new fact is the Sprint 3 window: **25 Nov, 19:00 WAT / 10:00 PT**.

**Source verification status.** Verified from live primary sources: official rules, overview, updates, resources, Firebase hybrid overview, Android get-started, Android configuration options, Android structured output, ML Kit Prompt API get-started, Android developer blog, Firebase AI Logic models, pub.dev `firebase_ai` package and changelog, pub.dev `gemini_nano_android`. **Not verified:** the Devpost FAQ page (`/details/faqs`) returns HTTP 403 to automated retrieval; its contents are not reproduced here. Any claim attributed to that page must be read manually in a browser before it is relied upon. No "near-verbatim" FAQ content has been invented.

---

# PHASE 0 — PRIMARY SOURCE EXTRACTION

## 0.1 Eligibility (verified, Official Rules §3)

- Above the age of majority in the country, state, province, or jurisdiction of residence at time of entry; at least 20 years old in Taiwan.
- Not a resident of, and not an organisation domiciled in: **Brazil, Quebec, Crimea, Russia, Italy, Syria, Sudan, Belarus, Cuba, Iran, North Korea**; nor any country designated by the US Treasury Office of Foreign Assets Control; nor any person/entity under US export controls or sanctions.
- Must have internet access as of 11 November 2026.
- Ineligible: employees, interns, contractors, and official office-holders of Google, Devpost, or any organisation involved in design, production, paid promotion, execution, or distribution of the contest; their parent companies, subsidiaries, affiliates, directors, officers, employees, agencies, representatives, agents; their immediate family (parents, siblings, children, spouses, life partners regardless of where they live); and members of their households.
- Individuals or organisations employed by a government agency, or whose participation would create a real or apparent conflict of interest in the Sponsor's sole discretion, are ineligible.
- If entering for an employer/organisation, the entrant warrants the entity has knowledge, consented, and that participation violates no internal policy or work-for-hire obligation.
- Sponsor reserves the right to verify eligibility and adjudicate disputes at any time. False information → immediate elimination (§16).

**Action:** confirm the entrant's residence is not on the excluded list before any build work. A technically perfect submission from an excluded jurisdiction is a zero.

## 0.2 Dates (verified, Official Rules §4)

| Event | Time |
|---|---|
| Contest / Submission Period opens | 11 Nov 2026, 13:30 PT |
| Submission Period closes | **30 Nov 2026, 14:00 PT** (page header: "Nov 30, 2026 @ 2:00pm PST") |
| Judging Period | 10 Dec 2026, 09:00 PT → 16 Dec 2026, 14:00 PT |
| Winners announced | On or around 21 Dec 2026, 12:00 PT |

Entrants are responsible for converting to their own time zone. The overview page's structured data lists `endDate` as `2026-11-30T17:00:00-05:00`, which equals 14:00 PT.

## 0.3 Prizes (verified, Official Rules §9)

| Winner | Cash | Extras | Qty |
|---|---|---|---|
| Grand Prize | $10,000 | Interview, Featured Blog Post, Social Media Mention | 1 |
| 1st Runner Up | $7,000 | Featured Blog Post, Social Media Mention | 1 |
| 2nd Runner Up | $4,000 | Social Media Mention | 1 |
| Best iOS | $3,000 | Social Media Mention | 1 |
| **Best Android** | **$3,000** | Social Media Mention | 1 |
| Best Web/Chrome | $3,000 | Social Media Mention | 1 |

Total: $30,000. "A submission can win one grand prize and up to one (1) 'Best of' category prize." No prize is awarded if there are no eligible entries in a category. Prizes are delivered within 60 days of receipt of completed required forms; winner affidavits and W-9/W-8BEN documentation are mandatory, with 3 business days to respond to notification and 10 business days to return documents.

## 0.4 What counts as a valid Project (verified, §6)

- A Gen AI application built with **Firebase AI Logic** together with supported Firebase products "such as: AppCheck, RemoteConfig, Firestore and Authentication."
- At least one platform: Web (Chrome) with Gemini Nano 4; **Android with Gemini Nano 4 via Firebase AI Logic**; iOS with Apple Foundation Models via Firebase AI Logic. Multi-platform is preferred for the Grand Prize; the page explicitly states "An outstanding single-platform app can still win."
- "Firebase AI Logic requires App Check; debug tokens are accepted in submissions."
- New projects and significantly updated existing projects are eligible; pre-existing code must be disclosed and a summary of what was built during the submission period provided.
- Third-party SDKs/data must be used in accordance with their terms and licensing.
- Must be installable and run consistently on the declared platform and function as depicted in the video and text description.

## 0.5 Submission requirements (verified, §6)

1. Platform selection; submissions are associated with the selected platform, but Sponsor/Administrator may reassign categories.
2. Text description covering how Firebase AI Logic was used, features and functionality, and value proposition.
3. Public GitHub or GitLab repository containing all source, assets, and instructions; must "demonstrate the use of Firebase AI Logic at runtime in your code — imported and actually called (a library import, an app/backend entry point, or a loaded agent/flow/MCP config), not just named in the README."
4. Repository must be public and open source with a license file "detectable and visible at the top of the repository page (in the About section)." Apache preferred; any OSI-approved license acceptable.
5. Demonstration video: shows the project functioning on the declared platform; ≤3 minutes (only first 3 minutes evaluated if longer); uploaded to and publicly visible on **YouTube**; link provided on the submission form; in English or with English subtitles.
6. Testing access: link to a working project, functioning demo, or test build; if private, credentials in testing instructions. Project must be available **free of charge** without restriction through end of Judging Period. **No production API keys, live Google Cloud project secrets, confidential commercial data, or PII** in repository, submission form, or testing instructions.
7. English required at minimum; all submission materials in English or translated.
8. Multiple submissions allowed only if each is "unique and substantially different."
9. Original, solely owned work; no IP violation; open-source components must be licensed and built upon.
10. No financial/preferential support from Sponsor or Administrator before the end of the Submission Period (funding, investment, contract, commercial licence).
11. Prohibited content: derogatory, offensive, threatening, defamatory, obscene, discriminatory, unlawful, third-party advertising or logos implying endorsement, or violating third-party rights.
12. **Post-deadline commits are not evaluated** except for permitted infringement/PII remediations. Drafts may be saved before the deadline; no changes after it.

## 0.6 Google Account Quota (verified, overview and §5)

- Free tier covers text inference; quota form is for billing-required models (e.g., image generation). No purchase required.
- One account per entrant, per project, per sprint; individuals or a team's representative only; re-apply in a later sprint for a new project.
- Accounts valid **4 days** from issuance; not guaranteed; entrant pays fees beyond provisioned quota.
- Request windows: Sprint 1 by 11 Nov 00:00 PT → sent 12 Nov; **Sprint 2 by 18 Nov 10:00 PT → sent 19 Nov**; Sprint 3 by 25 Nov 10:00 PT → sent 27 Nov.
- Resources page adds: registration on Devpost, eligibility check by Devpost, identity verification (photo ID + selfie via third party), approval email, credentials by email on Thursday, sign in in an incognito window, create a project, add Firebase, then build.

## 0.7 Judging (verified, §8 and overview)

- **Stage One — pass/fail viability:** includes all required submission materials, reasonably addresses a Challenge, reasonably applies requirements.
- **Stage Two — four equally weighted criteria, each scored 1–5, averaged:**

| Criterion | Verbatim definition |
|---|---|
| Technological Implementation | How well is the project built, and how effectively does it use Firebase AI Logic hybrid inference as part of the solution? |
| Design | Does the project deliver a complete, coherent product experience, not just a technical proof of concept? |
| Potential Impact | Does the project make a credible, specific case for solving a real problem for a real audience, and does the solution address it based on what's demonstrated? |
| Quality of the Idea | Is this a creative, non-obvious use of Firebase AI Logic, and does the team show genuine understanding of the problem space? |

- Highest score per category → potential winner; highest across all categories → Grand Prize. Ties broken by criterion order, then judge vote. Judges may use expert panels, peer review, or automated AI-driven analysis, in one or more rounds. Judges are not required to test the project and may judge solely from text, images, and video. Verdicts final and binding.

**Consequence for design:** every one of the four criteria must be satisfied by artefacts a judge can see without running the app — README, screenshots, and video. Never rely on a judge installing the build to discover the hybrid behaviour.

## 0.8 State of hybrid on-device support in Flutter (verified)

| Capability | Native Android Kotlin/Java | Flutter `firebase_ai` 5.2.0 |
|---|---|---|
| `FirebaseAIOnDevice.checkStatus()`, `download()`, `warmUp()` | Yes | No |
| `OnDeviceConfig`, `InferenceMode` (4 modes) | Yes | No |
| Response `inferenceSource` (`ON_DEVICE` / `IN_CLOUD`) | Yes | No |
| Hybrid structured output via KSP `@Generable` | Yes | No |
| Cloud-only `generateContent`, structured output, Live API, tools | Yes | Yes |
| On-device Gemini Nano via Firebase AI Logic hybrid SDK | Yes | **No** |
| Third-party `gemini_nano_android` 1.3.0 (unverified publisher, MIT) | n/a | On-device only; its own README leaves cloud fallback as commented-out placeholder code and references the retired `FirebaseVertexAI` class |

`gemini_nano_android` is not a Firebase AI Logic hybrid implementation. Using it alone would fail the "runs on Firebase AI Logic" requirement. It may be used only as a *secondary* on-device comparison path, never as the primary hybrid engine. The primary engine must be the native Firebase AI Logic SDK behind a MethodChannel.

## 0.9 Native hybrid API facts (verified)

- Experimental. "not subject to any SLA or deprecation policy and could change in backwards-incompatible ways." ML Kit Prompt API is beta.
- On-device requires Firebase AI Logic SDK v17.10.0+ / BoM v34.10.0+; current get-started pins `firebase-ai:18.2.0`, `firebase-ai-ondevice:16.0.0-beta08`, `firebase-appcheck-debug:20.1.0`.
- `firebase-ai-ondevice` requires **minSdk 26**; `firebase-ai` alone requires 24.
- On-device capabilities: single-turn text generation only (streaming or non-streaming); text→text; one Bitmap + text→text; structured output (JSON and enums). No chat, no tools, no audio/video/PDF, no >1 image, no >4000 tokens, no URLs in prompts, no image generation.
- On-device validated for **English and Korean only**; foreground only; AICore per-app quota → `ErrorCode.BUSY` (use exponential backoff) and `PER_APP_BATTERY_USE_QUOTA_EXCEEDED`.
- Not supported on devices with **unlocked bootloaders**. Common errors: 4-CONNECTION_ERROR/601-BINDING_FAILURE (update AICore, reinstall), 3-PREPARATION_ERROR/606-FEATURE_NOT_FOUND (AICore config not yet downloaded, may take minutes to hours), 1-DOWNLOAD_ERROR/0-UNKNOWN (network, wait, retry). Always call `checkStatus()` before showing AI UI.
- AICore downloads the model (~1 GB+); only one model per device; another app's download satisfies `AVAILABLE`.
- `PREFER_ON_DEVICE` logs an error on-device then falls back to cloud; `PREFER_IN_CLOUD` falls back only when offline and throws on other failures; `ONLY_*` throws.
- Multi-turn chat and tool requests **do not** automatically fall back from on-device. Use `ONLY_IN_CLOUD` for those.
- Structured output on-device/hybrid **requires** KSP `@Generable` on a Kotlin `data class` with an empty `companion object`; manual `JsonSchema` is cloud-only (`ONLY_IN_CLOUD`). Enums must be wrapped in a `@Generable` data class.
- Current free cloud models (verified 18 Nov 2026): `gemini-4-hydrogen` (stable, no billing), `gemini-3.8-flash` (stable, no billing), `gemini-3.5-flash-lite` (stable, no billing). `gemini-4-hydrogen` supports Google Search grounding and structured output. Avoid deprecated names from older tutorials.

---

# PHASE 1 — TECHNICAL DOMINATION OF FLUTTER ANDROID HYBRID INFERENCE

## 1.1 Dependency set (known-compatible, 18 Nov 2026)

`pubspec.yaml`:

```yaml
environment:
  sdk: '>=3.5.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^5.1.0
  firebase_app_check: ^0.5.1
  firebase_ai: ^5.2.0          # cloud-only path in Dart; no hybrid API
  cloud_firestore: ^6.0.0      # verify latest against pub.dev at build time
  firebase_remote_config: ^6.0.0
  flutter_riverpod: ^3.0.0
  riverpod_annotation: ^3.0.0
  go_router: ^16.0.0
  shared_preferences: ^2.5.0
  intl: ^0.20.0

dev_dependencies:
  build_runner: ^2.5.0
  riverpod_generator: ^3.0.0
```

Version constraints above reflect the `firebase_ai` 5.2.0 dependency set, which is authoritative for core/app-check/ai. Pin any remaining plugin to its current pub.dev stable release at scaffold time and run `flutter pub get` before writing feature code.

Native `android/app/build.gradle.kts`:

```kotlin
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("com.google.gms.google-services")
    id("com.google.devtools.ksp")
    id("org.jetbrains.kotlin.plugin.serialization")
}

android {
    defaultConfig {
        minSdk = 26          // mandatory for firebase-ai-ondevice
        targetSdk = 36
    }
}

dependencies {
    implementation(platform("com.google.firebase:firebase-bom:35.2.0"))
    implementation("com.google.firebase:firebase-ai")
    // On-device SDK is NOT in the BoM — pin explicitly.
    implementation("com.google.firebase:firebase-ai-ondevice:16.0.0-beta08")
    implementation("com.google.firebase:firebase-appcheck-debug")
    ksp("com.google.firebase:firebase-ai-ksp-processor:17.0.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.9.0")
}
```

## 1.2 Bootstrap sequence (`lib/main.dart`)

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,   // accepted by the rules
  );
  await HybridAiBridge.instance.checkModelStatus();   // warms status + UI badge
  runApp(const ProviderScope(child: AirGapApp()));
}
```

App Check enforcement must be confirmed in Console → Security → App Check → APIs tab: the Firebase AI Logic row must not read `Unenforced`. Register the debug token printed in logcat (`D DebugAppCheckProvider: Enter this debug secret...`) under Apps → Manage debug tokens. **Never commit the debug token.** The rules permit debug tokens; the Firebase docs still instruct keeping debug tokens and debug builds private. Resolution: the repository ships a dedicated hackathon Firebase project's `google-services.json` (a client config, not a server secret) and JUDGES.md instructs the judge to read their own token from logcat and register it if 403 occurs — or, if the shipped token is used, place it only in a local `android/app/google-services.properties`-style untracked file and document the value in JUDGES.md, which is itself public, so prefer the "judge registers own token" path. If the native SDK returns 403 despite Dart activation, install `DebugAppCheckProviderFactory.getInstance()` in the native `Application.onCreate()` before Flutter attaches and re-verify.

## 1.3 Native model factory (Kotlin, owned by the plugin)

```kotlin
@OptIn(PublicPreviewAPI::class)
private fun modelFor(mode: InferenceMode): GenerativeModel =
    Firebase.ai(backend = GenerativeBackend.googleAI()).generativeModel(
        modelName = "gemini-4-hydrogen",     // free stable cloud model, Nov 2026
        onDeviceConfig = OnDeviceConfig(
            mode = mode,
            modelOption = OnDeviceModelOption.PREVIEW_FAST,
            maxOutputTokens = 256,
        ),
    )
```

- `PREVIEW_FAST` maps to Gemini Nano 4 Fast (Gemma 4 E2B) on capable devices; `PREVIEW` maps to Nano 4 Full (E4B); `STABLE` maps to Nano 3/2 and is the default. Preview models require enrollment in the AICore Developer Preview guide.
- For the structured verdict use `model.generateObject(Verdict.firebaseAISchema(), prompt)` and `response.getObject()`.
- For the cloud-only deep briefing use a second model with `OnDeviceConfig(InferenceMode.ONLY_IN_CLOUD)` and enable `Grounding with Google Search`; this is the capability the on-device model cannot perform.

```kotlin
@Serializable
@Generable(description = "Triage verdict for a suspicious message")
data class Verdict(
    @Guide(description = "one of: LIKELY_SCAM, SUSPICIOUS, LIKELY_LEGITIMATE, UNKNOWN")
    val risk: String,
    @Guide(description = "Short plain-language reason, maximum 40 words")
    val reason: String,
    @Guide(description = "Concrete next action for the user, maximum 20 words")
    val nextAction: String,
    @Guide(description = "Confidence from 0 to 1")
    val confidence: Double,
) { companion object }
```

## 1.4 The four inference modes and when each earns points

| Mode | Behaviour | Use in this product |
|---|---|---|
| `PREFER_ON_DEVICE` | Try local; on failure log and fall back to cloud | Default for first-pass triage. Maximum "hybrid" score: visible local success plus visible, explained fallback |
| `ONLY_ON_DEVICE` | Try local; otherwise throw | Privacy toggle. Proves no data leaves the device; demonstrates honest failure when unsupported |
| `PREFER_IN_CLOUD` | Cloud if online; fall back to local only when offline | Optional "quality first" toggle; demonstrates the reverse direction of the same SDK |
| `ONLY_IN_CLOUD` | Cloud or throw | Deep briefing with Google Search grounding; required because tools do not fall back |

## 1.5 Inference source and fallback reason on every response

The native response exposes `response.inferenceSource` → `ON_DEVICE` or `IN_CLOUD`. Dart receives:

```dart
enum InferenceSource { onDevice, inCloud, unknown }

class HybridResult {
  final String text;
  final InferenceSource source;
  final String requestedMode;
  final String fallbackReason;   // human-readable, never blank
  final int latencyMs;
  final String modelName;
  final String deviceStatus;
}
```

`fallbackReason` derivation in Kotlin, in priority order:
1. `ONLY_ON_DEVICE` + `checkStatus() != AVAILABLE` → "On-device model unavailable (status=X); private mode blocked the request. Nothing was sent to the cloud."
2. `PREFER_ON_DEVICE` + final source `IN_CLOUD` → "On-device model unavailable or request unsupported (cause: <exception message>); cloud fallback used."
3. `PREFER_IN_CLOUD` + final source `ON_DEVICE` → "Offline; cloud unreachable, on-device fallback used."
4. Success path → "On-device model available; no fallback." or "Cloud model selected by mode."

Every response card renders: source badge (`ON DEVICE` green / `IN CLOUD` blue), mode chip, reason line, latency, and model name. This is the single highest-leverage design decision for Technological Implementation and Design.

## 1.6 Offline and failure matrix

| Condition | Behaviour |
|---|---|
| No network, model AVAILABLE | `PREFER_ON_DEVICE` succeeds; `PREFER_IN_CLOUD` falls back to local; `ONLY_IN_CLOUD` throws with explicit "offline" reason |
| No network, model DOWNLOADABLE | On-device impossible; app shows "Offline and model not downloaded — demo sample verdict available from local cache" and marks result as `CACHED`, never as `ON_DEVICE` |
| Unsupported device / unlocked bootloader | `checkStatus()` → `UNAVAILABLE`; UI shows exact reason and a 30-second pre-recorded clip of a supported device performing the same flow |
| `BUSY` or battery quota | Exponential backoff 250/500/1000/2000 ms, max 4 attempts, then honest error |
| App Check 403 | Show "Attestation failed — register debug token (see JUDGES.md)"; never silently retry forever |
| AICore 601 / 606 | "AICore initialising — connect to Wi-Fi, wait, reboot"; expose raw code in an expandable diagnostics panel |
| Request >4000 tokens | Client-side pre-check; route to `ONLY_IN_CLOUD` and show reason "Input exceeds on-device 4000-token limit" |

## 1.7 MethodChannel bridge (Dart side)

```dart
class HybridAiBridge {
  static const _channel = MethodChannel('airgap/hybrid_ai');
  static final HybridAiBridge instance = HybridAiBridge._();
  HybridAiBridge._();

  Future<Map<String, dynamic>> checkStatus() =>
      _channel.invokeMethod<Map<String, dynamic>>('checkStatus').then(
            (m) => m ?? {'status': 'UNKNOWN', 'message': 'Bridge unavailable'},
          );

  Future<HybridResult> triage(String text, String mode) async {
    final m = await _channel.invokeMapMethod<String, dynamic>('triage', {
      'text': text,
      'mode': mode,
    });
    if (m == null) throw const HybridException('Native bridge returned null');
    return HybridResult(
      text: m['text'] as String? ?? '',
      source: switch (m['source']) {
        'ON_DEVICE' => InferenceSource.onDevice,
        'IN_CLOUD' => InferenceSource.inCloud,
        _ => InferenceSource.unknown,
      },
      requestedMode: m['requestedMode'] as String? ?? mode,
      fallbackReason: m['fallbackReason'] as String? ?? 'Reason unavailable',
      latencyMs: m['latencyMs'] as int? ?? 0,
      modelName: m['modelName'] as String? ?? '',
      deviceStatus: m['deviceStatus'] as String? ?? '',
    );
  }

  Future<HybridResult> deepBrief(String text) =>
      triage(text, 'ONLY_IN_CLOUD').then((r) => r);  // native switches to grounded model
}
```

Kotlin side implements `MethodChannel.MethodCallHandler` with `checkStatus`, `triage`, `deepBrief`, uses `CoroutineScope(Dispatchers.IO)` for `generateObject`, catches `GenAiException` and maps error codes to the reason strings above, and returns a `Map<String, Any?>`. Register the channel in a `FlutterPlugin` attached in `MainActivity.configureFlutterEngine`. Exact import paths for `FirebaseAIOnDevice`, `OnDeviceModelStatus`, `PublicPreviewAPI`, and `OnDeviceModelOption` must be resolved against the linked API reference during compilation; the documentation snippets omit imports.

## 1.8 Firestore, Remote Config, Auth

- **Firestore:** offline persistence on; collection `verdicts/{doc}` with fields `textHash`, `risk`, `source`, `fallbackReason`, `createdAt`, `schemaVersion`. Store a one-way hash of the message, never the message itself — privacy claim must survive the data layer. Security rules: authenticated-device-only writes, no public reads; for the hackathon, anonymous Auth + rules restricting to `request.auth != null`.
- **Remote Config:** keys `cloud_model_name`, `on_device_category` (`PREVIEW_FAST`/`PREVIEW`/`STABLE`), `default_mode`, `triage_prompt_version`, `deep_brief_enabled`. This satisfies the documented recommendation to control model names remotely and lets the demo switch models without rebuilding. Fetch on startup with a 12-hour cache; activate immediately for the judging build.
- **Auth:** anonymous sign-in only, to scope Firestore documents. No PII, no email, no account creation screen.

## 1.9 Making hybrid the star

1. Persistent top-bar "ENGINE" pill showing device model status.
2. Per-response source badge and reason line (§1.5).
3. Mode selector with four explicit choices and one-line explanations.
4. "Private mode" toggle mapping to `ONLY_ON_DEVICE`, with a lock icon and a sentence: "Nothing leaves this device."
5. "Deep check" button mapping to `ONLY_IN_CLOUD` with Google Search grounding and a pre-consent sheet naming exactly what is transmitted.
6. Diagnostics drawer: requested mode, effective source, status, latency, error code, model name.
7. No fake on-device indicator anywhere. If the device cannot run the model, show that — truth is the differentiator.

---

# PHASE 2 — CONCEPT GENERATION AND RUTHLESS SELECTION

Scores use the four official criteria, 1–5 each. Total out of 20. "Hybrid necessity" describes whether the core value collapses under pure-cloud or pure-on-device execution.

| # | Concept | Tech | Design | Impact | Idea | Total | Hybrid necessity |
|---|---|---:|---:|---:|---:|---:|---|
| 1 | **AIRGAP v2 — private inference boundary with local-context verification** | 5 | 5 | 5 | 5 | **20** | Collapses both ways: pure cloud cannot read private local context without exposing it; pure on-device cannot access fresh web-grounded knowledge. The enforceable boundary is the product |
| 2 | ReceiptLedger — on-device receipt → JSON, cloud multi-receipt analytics | 5 | 4 | 4 | 3 | 16 | Cloud analytics is replaceable with local aggregation; idea is well-trodden |
| 3 | FieldScribe — offline inspection notes structured locally, cloud report writing | 4 | 4 | 4 | 4 | 16 | Genuine, but demo needs too much domain setup |
| 4 | TrailMate — offline trail guidance, cloud live conditions | 4 | 4 | 4 | 4 | 16 | Requires external weather/data API; adds a failure domain |
| 5 | StudySignal — offline quiz generation, cloud explanations | 4 | 4 | 4 | 3 | 15 | Strong impact, common category; cloud step feels optional |
| 6 | QuietJournal — private journal summary, cloud reflection | 4 | 5 | 3 | 3 | 15 | Privacy story good; impact diffuse, "real audience" weak |
| 7 | MealMap — pantry → offline recipes, cloud nutrition grounding | 4 | 4 | 4 | 3 | 15 | Official Firebase sample territory; low non-obviousness |
| 8 | PolicyPal — on-device sensitive document summary, cloud clause research | 4 | 4 | 4 | 4 | 16 | Real need, regulated domain raises judge caution and demo length |

**Selected: Concept 1, AIRGAP v2 — the private inference boundary.**

Justification against the four criteria and the 12-day clock:
- **Technological Implementation (5):** all four inference modes used as enforceable policy; `inferenceSource` on every answer; KSP structured output; App Check, Remote Config, Firestore offline; and a MethodChannel bridge that visibly solves a real SDK gap. The local-context store is readable only by the on-device path, so the architecture itself enforces the claim.
- **Design (5):** one input, a local-context manager, a policy selector, a data-boundary receipt, a consent sheet and diagnostics. Complete in six screens, demoable in 90 seconds, time-to-value under 20 seconds via bundled demo data.
- **Potential Impact (5):** named audience with a hard constraint — a person handling sensitive family or client information who needs AI help but cannot upload case details. The receipt *demonstrates* impact ("Sent to cloud: NOTHING"); the claim does not rest on prose. Reach is broader than the incumbent feature, which is confined to two Google apps, non-contacts, English-first, and a limited country list.
- **Quality of Idea (5):** hybrid inverted from optimisation to enforcement. On-device is the trusted enclave; cloud is the fresh knowledge source; the inference modes are the policy. Provenance is the product and non-redactable local context is the moat, which defeats the one-prompt cloud test.
- **Timeline:** no backend beyond Firebase, no external APIs, no model training, no complex navigation. The core can be end-to-end by 21 November, leaving nine days for hardening and video. The v2 additions are prompt, copy and three UI panels — no architectural change.

Discarded concepts are not revisited. Scope changes after 24 November are rejected unless they remove work.

---

# PHASE 3 — WINNING PRODUCT ARCHITECTURE: AIRGAP v2

## 3.1 Product statement

AIRGAP v2 is an Android app that answers a question using private local context that never leaves the device, then displays a data-boundary receipt stating where the answer was computed, what was transmitted, and why. On-device inference is the trusted enclave; the cloud is the fresh knowledge source; the four SDK inference modes are the enforcement policy. Gemini Nano is used when available; cloud fallback is explicit, explained and never silent. The suspicious message is the demo workload, not the product's identity.

## 3.1a The three v2 mechanisms that produce the perfect score

1. **Local-context store (on-device only).** The app holds known senders, known couriers, previously reported numbers and the user's prior verdicts locally. The on-device prompt includes this context. No cloud request ever contains it — only a redacted abstract description. The on-device path is therefore *necessary*, not merely faster: a cloud-only version cannot produce the same answer because it cannot see this state. This defeats the free-AI test and is the moat.
2. **Data-boundary receipt.** Every result carries: effective source, requested mode, model name, latency, `Sent to cloud: NOTHING | REDACTED SUMMARY | FULL TEXT`, and the human-readable reason. The boundary becomes a verifiable product surface rather than a marketing claim. Judges see impact without installing anything.
3. **Policy, not routing.** `ONLY_ON_DEVICE` is a hard guarantee that throws rather than leaks. `ONLY_IN_CLOUD` is the only path permitted to transmit, and it is gated by a consent sheet. `PREFER_ON_DEVICE` logs and falls back with a visible reason. `PREFER_IN_CLOUD` demonstrates the reverse direction. The modes are a security policy expressed through the SDK — a non-obvious use of Firebase AI Logic.

## 3.2 Feature list by hybrid dependency

**Requires on-device (must):**
- F1 — First-pass triage returning `Verdict` JSON from `ONLY_ON_DEVICE`/`PREFER_ON_DEVICE`.
- F2 — Private mode that forbids all network transmission (`ONLY_ON_DEVICE`).
- F3 — Device model status panel from `FirebaseAIOnDevice.checkStatus()`.
- F4 — Local cache of the last 20 verdicts (hashed input only) available offline.
- F4a — Local-context store of known senders, couriers, prior reports and prior verdicts; readable only by the on-device path, never transmitted.
- F4b — Data-boundary receipt on every result: source, mode, model, latency, what was sent, and why.

**Requires cloud (must):**
- F5 — Deep check with `ONLY_IN_CLOUD` + Google Search grounding, returning cited threat context.
- F6 — Fallback demonstration when the local model is unavailable, with visible reason.

**Supporting (must):**
- F7 — Sample scam/SMS loader ("Load demo") bundled in assets.
- F8 — Mode selector for all four inference modes.
- F9 — Diagnostics drawer with source, reason, latency, error codes.
- F10 — Firestore history with offline persistence; anonymous Auth; no plaintext message storage.

**Nice-to-have (only after core freezes):**
- F11 — Share-sheet target to receive SMS text.
- F12 — Screenshot (Bitmap) triage via single-image on-device path.
- F13 — Remote Config-controlled prompt A/B text.

## 3.3 User flows

**Happy path:** Open → status pill reads `ON-DEVICE MODEL AVAILABLE` → tap "Load demo" (or paste SMS) → tap "Triage" → verdict card with `ON DEVICE` badge, risk, reason, next action, confidence, 400 ms latency → tap "Deep check" → consent sheet → `IN CLOUD` badge with grounded sources and reason "Fresh threat intelligence requires web grounding; on-device model has no tools."

**Offline path:** Airplane mode → status pill `ON-DEVICE MODEL AVAILABLE` → triage still works → deep check returns "Offline; cloud unreachable" reason and offers cached result marked `CACHED`.

**Privacy-max path:** toggle Private mode → `ONLY_ON_DEVICE` → results always `ON DEVICE`; on unsupported hardware the app shows "Blocked: model unavailable; nothing transmitted" and does not fall back.

**PREFER_IN_CLOUD path:** toggle Quality-first → cloud attempted; if offline, local fallback with reason shown.

**Error/recovery:** App Check 403 → diagnostic sheet with token registration steps; AICore 606 → "AICore initialising" with retry; `BUSY` → backoff; >4000 tokens → forced cloud with explicit reason.

## 3.4 State management (Riverpod)

```
lib/
  main.dart
  app.dart                       # MaterialApp.router, theme
  core/
    firebase_bootstrap.dart
    remote_config_service.dart
    firestore_repository.dart
    model_status.dart            # ModelStatusNotifier
  features/triage/
    data/hybrid_ai_bridge.dart   # MethodChannel
    data/triage_repository.dart  # bridge + cache + Firestore
    application/triage_controller.dart  # AsyncNotifier<TriageState>
    domain/verdict.dart
    domain/inference.dart        # enum InferenceMode, InferenceSource, HybridResult
    presentation/triage_screen.dart
    presentation/verdict_card.dart
    presentation/source_badge.dart
    presentation/mode_selector.dart
    presentation/diagnostics_sheet.dart
  shared/widgets/consent_sheet.dart
```

Providers: `modelStatusProvider` (Stream from periodic `checkStatus()`), `remoteConfigProvider`, `triageControllerProvider` (AsyncNotifier holding `AsyncValue<HybridResult>`), `historyProvider`, `privacyModeProvider`, `selectedModeProvider`. All I/O in `TriageRepository`; controllers contain no platform calls. `Verdict.fromJson` validates required keys and clamps confidence to [0,1] before UI.

## 3.5 Data architecture

- Local: SharedPreferences for mode and privacy toggle; an in-memory ring buffer of 20 results persisted to a Firestore offline cache. Message text is never written to disk; only `sha256(text)` and the structured verdict.
- Firestore: `verdicts` collection, doc id = `uid_hash`, fields as §1.8. Rules:
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /verdicts/{doc} {
      allow read, write: if request.auth != null
                          && request.auth.uid == resource.data.userId;
    }
  }
}
```
- Grounding: prompts include a fixed, versioned rule block from Remote Config; no user data in the system instruction.
- The demo input is a bundled asset, so the judge never types sensitive data.

## 3.6 Hybrid routing logic

| State | Default mode | Override behaviour |
|---|---|---|
| Model `AVAILABLE`, online | `PREFER_ON_DEVICE` | Private → `ONLY_ON_DEVICE`; Deep → `ONLY_IN_CLOUD`; Quality → `PREFER_IN_CLOUD` |
| Model `AVAILABLE`, offline | `PREFER_ON_DEVICE` | Deep blocked with reason; Quality → local fallback |
| Model `DOWNLOADABLE` | `PREFER_ON_DEVICE` → cloud fallback with reason | Private blocked |
| Model `UNAVAILABLE` | `PREFER_ON_DEVICE` → cloud fallback with reason | Private blocked |
| Input >4000 tokens or image-only | forced `ONLY_IN_CLOUD` with reason | Private blocked before transmission |
| Multi-turn or tools requested | forced `ONLY_IN_CLOUD` | Never attempt on-device |

## 3.7 Demo mode (zero friction)

A "DEMO" button on the home screen loads a bundled SMS: "Your package could not be delivered. Confirm your card number at http://bit.ly/xyz to avoid a $40 fee." One more tap runs triage. A second demo button loads a legitimate message. A third demonstrates the unsupported-device explanation. Judge time-to-value: under 20 seconds, no typing, no account, no documentation.

## 3.8 Screen inventory

| Screen | Purpose | States |
|---|---|---|
| Home | Input, demo buttons, engine pill, mode selector, local-context summary | Empty / loading / result / error |
| Local context | Manage known senders, couriers, prior reports — explicitly labelled "never transmitted" | Empty / added / removed |
| Verdict card | Risk, reason, next action, confidence, source badge, latency, model | On-device / in-cloud / cached |
| Deep check sheet | Consent + what is transmitted | Confirm / cancel / offline |
| Diagnostics | Status, mode, source, reason, error codes, App Check help | Collapsed / expanded |
| History | Hashed local history | Empty / list / offline banner |
| About | Privacy model, hybrid explanation, links | Static |

Material 3: dark theme, green for on-device, blue for cloud, amber for cached/fallback, red for blocked. 48 dp minimum touch targets. Loading uses a determinate label ("Checking on-device model…", "Contacting cloud…") never a spinner alone.

## 3.9 Three-minute video plan (target 2:20)

| Time | Shot | Voice-over / on-screen text |
|---|---|---|
| 0:00–0:20 | Split screen: cloud upload animation crossed out vs. phone with lock icon | "Every AI assistant asks you to trust it. AIRGAP shows you the boundary — what stayed on your phone, what left, and why." |
| 0:20–0:35 | App open, local-context panel labelled "never transmitted", demo load | "This is private context the cloud can never see. The on-device model uses it locally." |
| 0:35–0:55 | Triage tap → `ON DEVICE` badge, verdict, 0.4 s latency | "Gemini Nano on device. No network request. No cost." |
| 0:55–1:10 | Airplane mode toggle → triage again | "Offline, in a lift, on a plane — same answer." |
| 1:10–1:35 | Private mode toggle → blocked state on unsupported emulator | "Private mode refuses to fall back. If the model is absent, nothing is sent." |
| 1:35–2:00 | Back online, Deep check consent → `IN CLOUD` badge with grounded sources | "Deep check uses cloud grounding for fresh scam intelligence — the on-device model cannot do that." |
| 2:00–2:15 | Data-boundary receipt + diagnostics: all four modes, sources, reasons, "Sent to cloud: NOTHING" | "Every answer is a receipt: where it ran, what was sent, and why. The boundary is enforced, not promised." |
| 2:15–2:20 | Title card: repo, JUDGES.md, value line | "Hybrid inference that tells the truth about itself." |

Record at 1080p, English, captions burned in, YouTube public/unlisted-with-link, ≤3:00. Show a physical supported device for the on-device shots (Pixel 9/10 or Galaxy S25 per the supported-device list); use the emulator only for the explicit unsupported-state shot.

## 3.10 JUDGES.md — exact contents to ship

```markdown
# AIRGAP — Judge quick start

## What to verify
Every result card shows an ENGINE badge: ON DEVICE (green), IN CLOUD (blue),
or CACHED (amber), plus the requested mode, a plain-language fallback reason,
latency, and model name. This is the hybrid proof.

## Install
1. Use a supported device: Pixel 9/9 Pro/10/10 Pro or Samsung Galaxy S25 series.
   AI Core must be installed and updated from the Play Store.
2. `flutter pub get && flutter build apk --release`
3. `adb install build/app/outputs/flutter-apk/app-release.apk`
   Prebuilt APK is attached to the submission if available.
4. minSdk 26. Device bootloader must be locked.

## App Check
The build uses the debug provider, which the Official Rules explicitly accept.
On first launch, filter logcat for `DebugAppCheckProvider` and register the
printed token at Firebase Console > Security > App Check > Apps > Manage debug
tokens. If you see 403, this is the cause. Do not add the token to the repo.

## First run (under 60 seconds)
1. Tap DEMO (scam SMS) — no typing required.
2. Tap TRIAGE. Observe ON DEVICE badge and latency.
3. Enable airplane mode, repeat. Observe the same local path.
4. Tap DEEP CHECK, read the consent sheet, confirm. Observe IN CLOUD badge
   and the reason explaining that fresh web grounding requires the cloud.
5. Open Diagnostics to see checkStatus(), mode, source, reason, and error codes.

## Unsupported hardware
checkStatus() returns UNAVAILABLE and the app states so explicitly; Private
mode blocks instead of leaking data. A 30-second on-device recording is linked
in the submission so the local path is still verifiable.

## Privacy
Message text is never persisted and never included in Firestore. Only sha256
of the input and the structured verdict are stored, behind anonymous Auth.
No production secrets or PII are present in this repository.

## Build commands
flutter analyze
flutter test
flutter build apk --release
```

---

# PHASE 4 — TWELVE-DAY WAR PLAN (18–30 NOVEMBER 2026)

**Revision 2 (per §0.1b):** Day 0 and Day 1 have one objective only — a working MethodChannel returning a real `checkStatus()` value on a physical supported device. KSP `generateObject()` moves to Day 3. F11–F13 are cut, not deferred. If the bridge is not solid by the end of Day 2, delete every other planned feature and debug the bridge.

Rules from `hackathon-champion`: skeleton at the 25% mark, feature freeze four days out, code lock ~36 h out, submit 30+ minutes early. Language of completion only.

**Day 0 — 18 Nov (today).**
- Submit Google Account Quota Sprint 2 form **before 10:00 PT**; if missed, schedule Sprint 3 for 25 Nov 10:00 PT.
- Register on Devpost; verify eligibility against §0.1; confirm YouTube account can publish a public video.
- Create public GitHub repo; add Apache-2.0 LICENSE immediately so the About section shows it from day one.
- Scaffold Flutter project; `flutter create`; add dependencies from §1.1; `flutter pub get` passes.
- **Deliverable:** public empty repo with LICENSE, green dependency resolution, quota request submitted.

**Day 1 — 19 Nov.**
- Firebase project created; Android app registered; `google-services.json` in place (client config only).
- AI Logic console workflow completed; App Check enforced for AI Logic; debug token registered.
- Native Gradle set to minSdk 26; BoM 35.2.0; on-device and KSP dependencies resolved; `./gradlew assembleDebug` succeeds.
- **Deliverable:** empty Flutter app builds and installs on device; status check returns `AVAILABLE`/`DOWNLOADABLE` and is displayed.

**Day 2 — 20 Nov.**
- MethodChannel implemented: `checkStatus`, `triage`, `deepBrief`.
- `Verdict` `@Generable` data class + KSP schema generation compiles.
- First real `generateObject` call returns a typed verdict with `inferenceSource`.
- **Deliverable:** skeleton end-to-end — text in, verdict out, badge shows ON_DEVICE or IN_CLOUD. This is the 25% skeleton gate.

**Day 3 — 21 Nov.**
- All four inference modes wired; fallback reason strings complete; latency measured.
- Mode selector + source badge + verdict card implemented (functional, unstyled).
- Privacy mode blocks correctly; deep check uses grounded cloud model.
- **Deliverable:** core innovation demoable in 60 seconds. Kill criterion: if `inferenceSource` cannot be surfaced, stop feature work and debug the bridge until it is.

**Day 4 — 22 Nov.**
- Riverpod providers, repository, hashed history, Firestore offline, anonymous Auth, security rules.
- Remote Config keys live with default values.
- Error matrix §1.6 implemented, including backoff and explicit unsupported-device state.
- **Deliverable:** offline path and all error states pass on a real device and emulator.

**Day 5 — 23 Nov.**
- Material 3 UI: theme, icons, typography, empty/loading/success/error states, diagnostics drawer, consent sheet.
- Demo buttons and bundled sample messages.
- `flutter analyze` clean; first unit tests for `Verdict.fromJson` and reason derivation.
- **Deliverable:** judge-ready happy path, 20-second time-to-value.

**Day 6 — 24 Nov.**
- Video recorded (2:20 target), raw footage plus edited cut.
- README drafted: value proposition, Firebase AI Logic usage with exact file/line references, features, privacy model, install steps.
- JUDGES.md written per §3.10.
- **Kill criterion:** if the video cannot show a real on-device result, record the unsupported-state explanation plus the pre-recorded supported-device clip; never simulate a badge.
- **Deliverable:** video file, README, JUDGES.md.

**Day 7 — 25 Nov.**
- Feature freeze. Sprint 3 quota request by 10:00 PT if needed.
- Five full walkthroughs hunting break points; fix only defects.
- Screenshots captured for submission text.
- **Deliverable:** feature-frozen build, screenshot set.

**Day 8 — 26 Nov.**
- Security sweep: grep repo for keys, tokens, PII, personal names, `google-services.json` contents; verify `.gitignore`.
- License visible in About; repo public; all assets present.
- APK built and sideload-tested on a clean device.
- **Deliverable:** clean public repo + tested APK.

**Day 9 — 27 Nov.**
- Written submission text drafted: how Firebase AI Logic was used (bridge, native SDK, four modes, source reporting, structured output, App Check, Remote Config, Firestore), features, value proposition, named persona.
- Devpost submission form filled as draft with YouTube link, repo link, APK link.
- **Deliverable:** complete draft submission saved.

**Day 10 — 28 Nov.**
- Code lock. No new commits except defects.
- Final video export with captions; confirm public visibility and ≤3:00 runtime.
- Judge-path test from a fresh device following JUDGES.md only.
- **Deliverable:** locked build, published video, verified judge path.

**Day 11 — 29 Nov.**
- Final submission **36–48 hours early**.
- Re-open submission page after submission and confirm every field, link, and file.
- **Deliverable:** submitted and verified.

**Day 12 — 30 Nov.**
- Deadline 14:00 PT. No changes. Monitor Devpost forum/Discord #hackathon-help only for platform announcements.
- **Deliverable:** nothing changes; submission stands.

---

# PHASE 5 — RISK ANNIHILATION

| Risk | Preemptive countermeasure |
|---|---|
| Video >3:00 | Edit to 2:20; verify runtime in YouTube before submission; only first 3 minutes evaluated regardless |
| Video not public / geoblocked | Publish publicly; open an incognito window from a different network and confirm playback |
| Video lacks English | Burn in English captions; text description entirely English |
| No actual hybrid inference in code | Native Kotlin imports `com.google.firebase.ai.*`, creates `OnDeviceConfig`, reads `inferenceSource`; Dart repository calls MethodChannel; README cites exact files. The Flutter `firebase_ai` dependency alone is insufficient and is not relied on for hybrid |
| Judge device lacks Gemini Nano | Status panel shows exact reason; Private mode blocks honestly; 30-second supported-device clip in submission; video shot on supported hardware |
| Fake-looking on-device claim | No simulated badges anywhere; `CACHED` is a distinct state; raw error codes in diagnostics |
| App Check misconfigured | Enforce AI Logic in Console; debug token registered; JUDGES.md instructions; native factory fallback if Dart activation yields 403 |
| Debug token committed | `.gitignore` for local property files; pre-submission grep for UUID patterns; token supplied only via console registration by judge |
| Private repo / license invisible | Repo public from Day 0; Apache-2.0 LICENSE at root; confirm About section displays it |
| Secrets/PII in repo | No production keys; client `google-services.json` only; hashed inputs; no names in sample data; automated grep on Day 8 |
| High-friction testing | Demo buttons, prebuilt APK, JUDGES.md with exact commands, 60-second path |
| Written description ignores hybrid | Structured template: problem → named persona → Firebase AI Logic usage (with file references) → four modes → source visibility → privacy/cost/latency → features → value |
| Cloud fallback looks decorative | Deep check requires Google Search grounding, which on-device cannot do; Private mode forbids fallback; PREFER_IN_CLOUD demonstrates reverse fallback |
| On-device quota (`BUSY`) | Exponential backoff, max 4 attempts, honest error; demo runs once per judge flow |
| AICore not initialised (601/606) | `checkStatus()` before any AI UI; guided message; pre-recorded clip |
| Model retired / name changed | Remote Config `cloud_model_name`; current stable names `gemini-4-hydrogen`, `gemini-3.8-flash`, `gemini-3.5-flash-lite`; check models page on Day 1 |
| Experimental SDK breakage | Pin `firebase-ai-ondevice:16.0.0-beta08`; freeze versions Day 7; no upgrades after |
| Post-deadline commits not evaluated | Submit Day 11; freeze Day 10; no commits Day 12 |
| Missed quota window | Sprint 2 request Day 0; Sprint 3 fallback Day 7; design works entirely on free text tier |
| Multiple-submission rule | One submission only |
| Conflict-of-interest / ineligible residence | Verify §0.1 on Day 0 |
| Last-minute platform failure | Submit 36–48 h early; keep local PDF of every text field and screenshot of confirmation |
| Scope creep | Feature freeze Day 7; any new idea after that is logged, not built |
| Thin wrapper perception | Visible routing logic, four modes, structured output, failure states, and a documented bridge that solves a genuine SDK gap |
| Judge judges on text/video only | All four criteria evidenced in README, screenshots, and video; no dependence on live install |
| Judge says "Google Messages already does scam detection" | Lead the video with the boundary, not the scam; state the verified scope limits (two Google apps, non-contacts, English-first, limited countries); emphasise local context and provenance, which that feature does not provide |
| Judge says "this is just a hybrid router" | The local-context store is unreadable by the cloud and the receipt reports what was transmitted; the modes enforce policy rather than choose cost |
| Overclaiming the privacy guarantee | "Sent to cloud: NOTHING" is shown only for the on-device path; deep check says `FULL TEXT` / `REDACTED SUMMARY` truthfully; diagnostics expose the actual source |
| Telemetry leaks undermine "nothing transmitted" | Disable Analytics, Crashlytics and any other SDK that phones home; disclose that SHA-256 of short messages is brute-forceable and timestamps/sender IDs are still metadata |
| Simulated on-device result | Never simulate an `ON_DEVICE` badge; no rule permits it and §11 treats deception as grounds for disqualification. Record on real supported hardware |
| Video uploaded as unlisted | Publish **public** on YouTube — the rules require "publicly visible"; unlisted fails Stage One |
| On-device model confused with Nano Banana | Use `OnDeviceModelOption.PREVIEW_FAST` / `PREVIEW` / `STABLE` via AICore. `gemini-nano-banana-2.1` is a billable cloud image model and will fail |
| Multi-turn "chat" demo | Keep single-turn; on-device chat does not fall back and docs recommend `ONLY_IN_CLOUD` for chat |

---

## APPENDIX — PRIMARY SOURCES RETRIEVED 18 NOV 2026

1. https://firebasehybridaihackathon.devpost.com/
2. https://firebasehybridaihackathon.devpost.com/rules
3. https://firebasehybridaihackathon.devpost.com/updates
4. https://firebasehybridaihackathon.devpost.com/resources
5. https://firebasehybridaihackathon.devpost.com/details/faqs — **HTTP 403, not retrieved**
6. https://firebase.google.com/docs/ai-logic/hybrid
7. https://firebase.google.com/docs/ai-logic/hybrid/android/get-started
8. https://firebase.google.com/docs/ai-logic/hybrid/android/configuration-options
9. https://firebase.google.com/docs/ai-logic/hybrid/android/generate-structured-output
10. https://firebase.google.com/docs/ai-logic/get-started?platform=flutter
11. https://firebase.google.com/docs/ai-logic/models
12. https://developers.google.com/ml-kit/genai/prompt/android/get-started
13. https://developer.android.com/blog/posts/experimental-hybrid-inference-and-new-gemini-models-for-android
14. https://pub.dev/packages/firebase_ai and /changelog
15. https://pub.dev/packages/gemini_nano_android

Skill frameworks applied: `hackathon-champion` (rubric-first scoring, 25% skeleton gate, feature freeze, code lock, early submission, demo-before-code), `senior-prompt-engineer` (structured-output schema design, explicit format enforcement, validation of model outputs).
