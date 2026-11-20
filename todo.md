# AIRGAP — Resources Required for a Fully Working Submission

**Status:** code, brand, specs, tests and local git are complete. The items below are the remaining external resources and manual actions.

---

## 1. Firebase project (blocking — nothing runs without this)

| Step | Exact detail |
|---|---|
| Create project | Any name; Analytics not required |
| Add Android app | Package name **must** be `com.airgap.airgap` |
| Enable AI Logic | Console → AI Services → AI Logic → Get started → choose **Gemini Developer API** (free tier) |
| Enforce App Check | Console → Security → App Check → APIs tab → Firebase AI Logic row must **not** read `Unenforced` |
| Register debug token | After first launch, read token from logcat (`DebugAppCheckProvider`) → App Check → Apps → Manage debug tokens |

Generate the two missing config files:

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=<your-project-id> --platforms=android
```

This writes `android/app/google-services.json` and overwrites the placeholder `lib/firebase_options.dart`. The package name inside `google-services.json` must match `com.airgap.airgap` or the build fails.

## 2. Supported physical Android device (blocking for the on-device proof)

- Pixel 9 / 9 Pro / 10 / 10 Pro, or Galaxy S25-class device from the supported-device list.
- **Locked bootloader** — unlocked devices are explicitly unsupported by ML Kit GenAI.
- **AI Core** installed and updated from the Play Store; allow time for first-run initialisation.
- USB cable and working `adb`.
- `minSdk = 26` is already configured. An emulator reports `UNAVAILABLE` and cannot prove the on-device path.

**On-device category decision:** the native default is `PREVIEW_FAST`. Preview models may require **AICore Developer Preview enrollment**. If the device is not enrolled, set Remote Config key `on_device_category` to `STABLE` — no rebuild required. That is the safer judging default.

## 3. Google Account Quota (optional — skip unless needed)

Sprint 2 closed 18 Nov 19:00 WAT. **Sprint 3: 25 Nov, 19:00 WAT / 10:00 PT** — last window.

Only required for billing-required models or image generation. This app is text-only and uses `gemini-4-hydrogen` (free, no billing required), so it can be skipped entirely.

## 4. Public GitHub repository (blocking for submission)

```bash
git remote add origin https://github.com/<you>/airgap.git
git push -u origin main
```

Must be **public**. The Apache-2.0 `LICENSE` at root must be visible in the repository About section. Local git is already initialised with commits.

## 5. Demo video (blocking for submission)

- Screen recorder on the supported device.
- Voiceover or burned-in English captions.
- Target 2:20, **≤3:00**, **public** on YouTube (not unlisted).
- Follow the shot list in §3.9 of `WINNING_DOSSIER.md` and the steps in `JUDGES.md`: boundary first, on-device result, offline, private-mode block, cloud deep check, receipt.

## Already complete in this folder

Flutter 3.44.2 / Dart 3.12.2 toolchain, full Dart app, Kotlin hybrid bridge, Pigeon contract, Material 3 UI, brand assets, adaptive launcher icons, native splash, 9 passing tests, clean `flutter analyze`, passing debug APK build, all spec documents, Apache-2.0 license, local git history.

## Verification once the resources exist

```bash
flutter pub get
flutter analyze          # expect: No issues found
flutter test             # expect: 9/9
flutter run              # on the supported device
```

In-app judge path: download model if `DOWNLOADABLE` → load scam sample → Triage → confirm `ON DEVICE` receipt → airplane mode → Triage → Deep check consent → `IN CLOUD` with grounding sources → Diagnostics.

Then:

```bash
flutter build apk --release
```

Re-run the judge path from a clean install, then submit on Devpost at least 36 hours before **30 Nov, 23:00 WAT**.

**Honest caveat:** these resources make the app fully functional and submittable. They cannot guarantee a prize — judging is discretionary and 3,204 entrants are registered.
