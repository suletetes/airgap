# Contributing to AIRGAP

This repository is the source for a Flutter Android app that makes an inference boundary visible. Treat the boundary as production code, not as a demo trick. Every change must keep the receipt honest.

## Prerequisites

- Flutter 3.44 or newer with Dart 3.12 or newer
- Android SDK with API 26 or newer
- A Firebase project with AI Logic enabled
- A supported physical device for runtime proof: Pixel 9 or 10 class, or Galaxy S25 class, locked bootloader, AI Core installed

An emulator reports `UNAVAILABLE`. It can show the unsupported state and nothing more.

## Setup

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=<your-project-id> --platforms=android
flutter pub get
```

`flutterfire configure` writes `lib/firebase_options.dart` and `android/app/google-services.json`. Both are placeholders in the repository. Never commit the generated values.

Register the App Check debug token printed in logcat at Firebase Console > Security > App Check > Apps > Manage debug tokens. Never commit that token.

## Architecture

| Area | Entry point |
|---|---|
| Bootstrap | `lib/main.dart` |
| Routing and theme | `lib/app.dart` |
| State | `lib/application/providers.dart` |
| Domain | `lib/domain/` |
| Data | `lib/data/` |
| Presentation | `lib/presentation/` |
| Native implementation | `android/app/src/main/kotlin/com/airgap/airgap/HybridAiHandler.kt` |
| Bridge contract | `pigeons/hybrid_ai.dart` |

Full generated diagrams and their index are in `docs/diagrams/`.

## Non negotiable rules

- Keep one Dart call site for native inference in `lib/data/hybrid_ai_bridge.dart`.
- Build two prompts per request. Private context goes only into the `ONLY_ON_DEVICE` prompt.
- Keep every cloud prompt context free. Never merge the two strings.
- Keep requested mode and effective mode as separate fields on the receipt.
- Take the inference source from the SDK. Do not synthesise a badge.
- Let `ONLY_ON_DEVICE` block when the model is unavailable. Never add a silent fallback.
- Use App Check debug provider in debug builds and Play Integrity in release builds.
- Do not add Firestore, Authentication, Analytics, Crashlytics, or telemetry SDKs.
- Store only keyed HMAC-SHA256 digests and verdicts, capped at 20 entries. No raw message text.
- Keep touch targets at 48 dp. Show status with text and icons, not colour alone.
- Use straight punctuation in prose. No em dashes.

## Commands

| Task | Command |
|---|---|
| Analyze one file | `dart analyze lib/path/to/file.dart` |
| Format check one file | `dart format --output=none --set-exit-if-changed lib/path/to/file.dart` |
| One test file | `flutter test test/widget_test.dart` |
| Full analyze | `flutter analyze` |
| Full tests | `flutter test` |
| Release APK | `flutter build apk --release` |

Prefer the file scoped form while working. Run the full set before proposing a change.

## Changing the bridge

1. Edit `pigeons/hybrid_ai.dart` when request or reply shapes change.
2. Update `lib/data/hybrid_ai_bridge.dart` and `HybridAiHandler.kt` together.
3. Keep error codes and argument keys identical on both sides.
4. Regenerate the diagrams when routing or edge labels change. See `docs/diagrams/README.md`.
5. Verify with `flutter analyze` and `flutter test` before opening a pull request.

## Commits

Use the repository identity already configured on the machine. Do not run `git config user.name` or `git config user.email`. Do not add a `Co-Authored-By` trailer unless asked.

Write conventional subjects in lower case. Keep one logical change per commit. Order commits so build configuration comes before source, source before documentation.

Examples:

```text
chore: initialize repository and build configuration
feat: add AIRGAP hybrid Flutter Android app
docs: add portable architecture diagrams
docs: add repository URL to README
```

## What stays local

The following are gitignored on purpose and must remain on disk only:

- `devpost/` and `devpost.txt`
- `prompt.txt`, `todo.md`, `analyze.txt`
- `AUDIT_REPORT.md`, `CROSSCHECK_PROMPT.md`, `GAP_ANALYSIS.md`, `SKILLS_LOG.md`, `WINNING_DOSSIER.md`, `deep-research-report.md`
- `SPEC/` and the diagram generator scripts in `docs/diagrams/`

Do not force add them. They carry personal fields, research notes, or tooling that does not belong in the public submission.

## Pull request checklist

- [ ] Privacy invariant still holds in native code
- [ ] Receipt shows source, requested mode, and effective mode
- [ ] No new dependency without a clear reason
- [ ] No secret, keystore, or debug token in the diff
- [ ] `flutter analyze` and `flutter test` pass
- [ ] Diagrams regenerated if routing changed
- [ ] Commit subjects follow the convention above
