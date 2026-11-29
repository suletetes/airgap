# Agent Instructions

## Package Manager
Use **Flutter pub**: `flutter pub get`, `flutter pub upgrade`
`pubspec.lock` is committed. Do not edit it by hand.

## Target
Android only. `minSdk = 26`. Do not add iOS or web targets.
Native hybrid inference is Android only in this project.

## File-Scoped Commands
| Task | Command |
|---|---|
| Analyze one file | `dart analyze lib/data/hybrid_ai_bridge.dart` |
| Format check one file | `dart format --output=none --set-exit-if-changed lib/data/hybrid_ai_bridge.dart` |
| One test file | `flutter test test/widget_test.dart` |
| Full analyze | `flutter analyze` |
| Full tests | `flutter test` |
| Release APK | `flutter build apk --release` |

## Commit Attribution
Use the existing git identity. Do not run `git config user.name` or `git config user.email`.
Do not add a `Co-Authored-By` trailer unless the user asks.

## Key Conventions
- Single Dart call site for native AI: `lib/data/hybrid_ai_bridge.dart`
- Native implementation: `android/app/src/main/kotlin/com/airgap/airgap/HybridAiHandler.kt`
- Bridge contract source: `pigeons/hybrid_ai.dart`
- State: Riverpod controllers in `lib/application/providers.dart`
- Routing: GoRouter in `lib/app.dart`
- Build two prompts per request. Private context goes only into the `ONLY_ON_DEVICE` prompt.
- Cloud calls use a separate context-free prompt. Never merge the two strings.
- Receipt keeps requested mode and effective mode as separate fields. Source comes from the SDK.
- `ONLY_ON_DEVICE` blocks when unavailable. Never add a silent cloud fallback to it.
- App Check uses the debug provider in debug builds and Play Integrity in release builds.
- No Firestore, Authentication, Analytics, Crashlytics, or telemetry SDK. Do not add them.
- Firebase options are placeholders. Never commit real config, a keystore, or a debug token.
- History stores keyed HMAC-SHA256 digests only, capped at 20 entries. No raw message text.
- Touch targets are 48 dp. Status uses text and icons, not colour alone.
- Prose uses straight punctuation. No em dashes.

## Local Only Files
These are gitignored and must stay on disk: `devpost/`, `devpost.txt`, `prompt.txt`,
`todo.md`, `AUDIT_REPORT.md`, `CROSSCHECK_PROMPT.md`, `GAP_ANALYSIS.md`,
`SKILLS_LOG.md`, `WINNING_DOSSIER.md`, `analyze.txt`, `deep-research-report.md`,
`SPEC/`, `.agents/`, `skills-lock.json`, and the diagram generator scripts. Do not force add them.

## Change Safety
- Update `pigeons/hybrid_ai.dart` when bridge shapes change. Keep Dart and Kotlin in sync.
- Regenerate diagrams when routing or bridge edges change. See `docs/diagrams/README.md`.
- Do not claim runtime verification from static review. Run the commands above first.
