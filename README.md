# AIRGAP: Private Inference Boundary

AIRGAP is a Flutter Android app that answers a question with private notes that stay on the phone, then prints a receipt saying exactly where inference ran and what was transmitted.

This is an Android only submission for #BuildHybridAI 2026. The source is Apache 2.0 licensed.

![AIRGAP project thumbnail](assets/thumbnail/airgap-thumbnail.jpg)

| At a glance | Detail |
|---|---|
| Repository | https://github.com/suletetes/airgap |
| Product | Visible, user enforced boundary around AI inference |
| Platform | Android, API 26 and above |
| Stack | Flutter, Dart, Riverpod, GoRouter, Kotlin, Firebase AI Logic |
| Inference | Gemini Nano on device, Gemini cloud fallback, four selectable policies |
| Proof | Receipt with `inferenceSource`, requested mode, effective mode, and data sent |
| Privacy | Local context never enters a cloud prompt, history stores keyed HMACs only |
| Status | Template. Firebase config must be generated before the app runs |

## Contents

- [The idea](#the-idea)
- [What the app does](#what-the-app-does)
- [Inference policies](#inference-policies)
- [The data-boundary receipt](#the-data-boundary-receipt)
- [How Firebase AI Logic is used at runtime](#how-firebase-ai-logic-is-used-at-runtime)
- [Privacy and security model](#privacy-and-security-model)
- [Architecture](#architecture)
- [Architecture diagrams](#architecture-diagrams)
- [Prerequisites](#prerequisites)
- [Setup](#setup)
- [Remote Config keys](#remote-config-keys)
- [Verification](#verification)
- [Judge quick start](#judge-quick-start)
- [Troubleshooting](#troubleshooting)
- [Known limitations](#known-limitations)
- [Repository map](#repository-map)
- [License](#license)

## The idea

I started AIRGAP from a plain observation. Most hybrid demos treat on-device inference as a way to save money or reduce latency. That misses the more interesting case. A person handling a family matter or a client message often holds context they cannot upload to a cloud chatbot. Names, case numbers, a courier they already know. The cloud model would answer fine, but the upload itself is the problem.

I flipped the usual arrangement. I made the device the trusted enclave because it is the only place that can read private context. I treated the cloud as the fresh knowledge source because it alone has web grounding. The four inference modes became a policy the user can see and control, and I turned the original `inferenceSource` value from the SDK into an audit field on every answer.

I used the suspicious delivery message in the demo to give the model a job. The private context and the receipt are the point.

## What the app does

You paste a message or load one of the two bundled samples, add optional private context, pick a policy, and tap Triage. The app returns a risk verdict, a reason, a next action, and a confidence score. Under that sits the receipt. It shows the engine that answered, the mode you selected, the mode that actually ran, the model name, the latency, the data sent to the cloud, and a plain language explanation of why that path was chosen.

No badge is invented. The source field comes from `response.response.inferenceSource` in the native Firebase AI Logic SDK.

## Inference policies

| Policy | Behaviour | Private context |
|---|---|---|
| `ONLY_ON_DEVICE` | Runs locally. Blocks with a clear error if the model is unavailable. Nothing is transmitted. | Included in the local prompt |
| `PREFER_ON_DEVICE` | Runs locally when the model is ready. Falls back to cloud with a written reason when it is not. | Included only on the local path |
| `PREFER_IN_CLOUD` | Tries the cloud first. Falls back to the device if the cloud call fails and the model is available. | Included only on the local fallback |
| `ONLY_IN_CLOUD` | Runs in the cloud. A deep check adds Google Search grounding and asks for consent first. | Never included |

Deep check always forces cloud execution, because web grounding does not exist on the device. Private context is stripped from that request. The reason is shown on the receipt rather than hidden in a log.

## The data-boundary receipt

Every result carries these fields:

- Engine that answered, derived from the native inference source
- Requested mode, preserved as the user selected it
- Effective mode, after policy and length checks
- Model name and generation latency
- `SENT TO CLOUD`, which reads `NOTHING`, `FULL TEXT`, or `FULL TEXT (cloud attempt failed)`
- Human readable fallback reason
- Grounding source URLs when the deep check ran

Requested and effective mode are separate values. If you select local first and the device cannot serve the request, the card says so instead of rewriting history.

## How Firebase AI Logic is used at runtime

The official Flutter `firebase_ai` package does not expose the hybrid surface. There is no `OnDeviceConfig`, no inference mode selection, and no inference source reporting. This project uses a typed bridge to the native SDK instead.

| Layer | File | Role |
|---|---|---|
| Dart call site | `lib/data/hybrid_ai_bridge.dart` | One MethodChannel, error mapping, 25 second timeout, result parsing |
| Repository | `lib/data/triage_repository.dart` | Mode resolution, BUSY backoff, hashed history |
| Contract | `pigeons/hybrid_ai.dart` | Pigeon source of truth for the request and reply shapes |
| Native implementation | `android/app/src/main/kotlin/com/airgap/airgap/HybridAiHandler.kt` | Builds `OnDeviceConfig`, calls `generateObject`, reads `inferenceSource` |
| Native registration | `android/app/src/main/kotlin/com/airgap/airgap/MainActivity.kt` | Registers `com.airgap.airgap/hybrid_ai` |

The Kotlin layer builds two prompt strings per request. The private string contains your local context and reaches only an `ONLY_ON_DEVICE` execution. The context-free string is the only one a cloud call can see. That makes the privacy claim a property of the code, not a promise in the interface.

Structured output uses KSP `@Generable` with a schema, so answers do not depend on parsing free text.

Supporting Firebase products are App Check, with the debug provider in debug builds and Play Integrity in release builds, and Remote Config for model name, on-device category, prompt version, and the deep check switch.

## Privacy and security model

- Local context is appended only to prompts executed with `ONLY_ON_DEVICE`. Cloud prompts are built from a separate string, and the context is not sent across the bridge on a cloud-only call.
- If a private request cannot run locally, the call fails. It does not fall back and transmit. Oversized input under `ONLY_ON_DEVICE` is refused before any bridge call.
- Message text is never written to disk. History stores an HMAC-SHA256 of the input with a per-install key, plus the verdict, capped at 20 entries.
- Local context items you add are stored unencrypted in app-private `SharedPreferences`. They are excluded from Android backup and device transfer.
- No Analytics, Crashlytics, or third party telemetry SDK is included.
- Cleartext traffic is disabled in the Android manifest.
- Deep check is behind a consent sheet that states the message text will be sent. The native layer also refuses a grounded call without the consent flag.
- Debug App Check artefacts are excluded from release builds. Release signing reads `key.properties` when you provide it; the default `release` build is debug-signed for judging, while `productionRelease` fails without a real keystore.

## Architecture

```
lib/
  main.dart                  bootstrap, Firebase, App Check, config, warm up
  app.dart                   Material 3 theme and GoRouter routes
  application/providers.dart Riverpod controllers and state
  data/                      config, bridge, local store, repository
  domain/                    verdict, inference modes, result receipt
  design/app_tokens.dart     colour, type, spacing, motion tokens
  presentation/              screens, receipt card, consent, diagnostics

android/app/src/main/kotlin/com/airgap/airgap/
  MainActivity.kt            channel registration
  HybridAiHandler.kt         native Firebase AI Logic implementation

pigeons/hybrid_ai.dart       generated bridge contract source
test/widget_test.dart        unit coverage for core domain rules
```

## Architecture diagrams

Five generated views cover the whole system. Each one is close to square, and the SVGs are portable with every icon inlined. Source scripts, icon notes, and regeneration commands live in `docs/diagrams/`.

### Client stack and local data

![AIRGAP client stack](docs/diagrams/01-client-stack.svg)

### Native and cloud boundary

![AIRGAP native and cloud boundary](docs/diagrams/02-native-cloud.svg)

### Policy routing

![AIRGAP policy routing](docs/diagrams/03-policy-routing.svg)

### Prompt boundary and failover

![AIRGAP prompt boundary](docs/diagrams/04-prompt-boundary.svg)

### Flutter layer architecture

![AIRGAP Flutter layers](docs/diagrams/05-app-layers.svg)

Edge legend: solid dark grey is the primary synchronous call, dashed grey is configuration or a background read, dashed red is a blocked path or failover, and green is a privacy or security boundary. Regenerate every view with `python docs/diagrams/generate_diagrams.py` after any bridge or routing change.

## Prerequisites

- Flutter 3.44 or newer with Dart 3.12 or newer
- Android SDK with API 26 or newer
- A Firebase project with AI Logic enabled
- A supported physical device: Pixel 9, 9 Pro, 10, 10 Pro, or a Galaxy S25 class phone with a locked bootloader and AI Core installed from the Play Store
- An emulator will report `UNAVAILABLE` and can only demonstrate the unsupported state

## Setup

The repository intentionally ships without real Firebase credentials. Nothing runs until you generate them.

1. Create a Firebase project and enable AI Logic. Add an Android app with package name `com.airgap.airgap`.
2. Generate the config files:

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --project=<your-project-id> --platforms=android
   ```

   This overwrites `lib/firebase_options.dart` and writes `android/app/google-services.json`.

3. Install dependencies:

   ```bash
   flutter pub get
   ```

4. On first launch, filter logcat for `DebugAppCheckProvider` and register the printed token at Firebase Console > Security > App Check > Apps > Manage debug tokens. A 403 response means the token is not registered. The `main.dart` IDE configuration passes `AIRGAP_APP_CHECK_DEBUG_TOKEN` as a Dart define so the token stays stable across reinstalls. Never commit the token.

5. Build and install:

   ```bash
   flutter build apk --release
   adb install build/app/outputs/flutter-apk/app-release.apk
   ```

6. For a production release, add `android/key.properties` with `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`, then use the strict `productionRelease` Gradle task. The default `release` build falls back to debug signing when no keystore is present and must not be published.

## Remote Config keys

| Key | Default | Effect |
|---|---|---|
| `cloud_model_name` | `gemini-3.8-flash` | Cloud model identifier |
| `on_device_category` | `STABLE` | On-device model option. Use `PREVIEW_FAST` only if the device is enrolled in the developer preview |
| `default_mode` | `PREFER_ON_DEVICE` | Policy selected on first launch |
| `prompt_version` | `v1` | Prompt policy tag sent with each request |
| `deep_check_enabled` | `true` | Shows or hides the grounded cloud deep check |

Compiled defaults stay in force if the fetch fails.

## Verification

Run these before submitting:

```bash
flutter analyze
flutter test
flutter build apk --release
```

These three commands are enforced by the CI workflow in `.github/workflows/verify.yml` on every push and pull request. CI copies the example `google-services.json` for the build step because the real file is gitignored. Run them locally before submitting.

## Known limitations

- Android only. iOS and web are out of scope for this challenge.
- The on-device Firebase AI Logic SDK is pinned to `16.0.0-beta08` because the hybrid API is still in preview. Review the pinned version on upgrade; there is no stable equivalent today.
- On-device inference depends on specific hardware and a locked bootloader. An emulator can only show the unsupported state.
- Local context is stored as plaintext in app-private storage. It is not encrypted at rest with the Android Keystore. Treat the device itself as part of the trusted boundary.
- Model download progress is reported during development but the interface shows a simple downloading state.
- History is stored as hashed verdicts and has no dedicated screen yet.
- Release signing and Play Integrity need your own Firebase project and keystore.

A physical device run is still required. Static review is a finding, not a runtime guarantee.

## Judge quick start

See `JUDGES.md` for the short path and `docs/diagrams/` for the generated views. Submission copy is kept outside this repository because it contains personal fields.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Startup stops with a Firebase message | Placeholder options are still in place | Run `flutterfire configure` |
| App Check 403 | Debug token is not registered, or the release build uses Play Integrity without registration | Register the token, or register the app for Play Integrity |
| Engine pill reads `UNAVAILABLE` | Unsupported device, locked bootloader missing, or AI Core not installed | Use a supported physical device |
| `APP_CHECK` error card | Debug token revoked or not registered | Register the current token in the console |
| `QUOTA` error card | Cloud quota exhausted | Use an on-device policy or retry later |
| `TIMEOUT` error card | Model call exceeded 25 seconds | Check connectivity, retry, or switch policy |
| `BRIDGE_MISSING` error card | Native channel not registered after a Gradle change | Rebuild the app from scratch |

## Repository map

| Path | Purpose |
|---|---|
| `lib/` | Flutter application code |
| `android/` | Android host, Kotlin bridge, resources, Gradle build |
| `pigeons/` | Bridge contract source |
| `test/` | Unit tests for core domain rules |
| `docs/diagrams/` | Portable SVGs, PNG previews, diagram index |
| `JUDGES.md` | Short verification path |
| `AGENTS.md` | Canonical agent instructions |
| `CONTRIBUTING.md` | Contributor setup and review rules |

## License

Apache License 2.0. See `LICENSE`.
