# AIRGAP — Judge quick start

## What to verify

Every result card shows a **data-boundary receipt**: inference source, requested
mode, model, latency, `SENT TO CLOUD`, and a plain-language reason. This is the
hybrid proof. No badge is simulated; `source` comes from the native
`response.inferenceSource`.

## Install

1. Supported device: Pixel 9/9 Pro/10/10 Pro or Galaxy S25 series, **locked
   bootloader**, AI Core installed and updated from the Play Store.
2. `flutter pub get && flutter build apk --release`
3. `adb install build/app/outputs/flutter-apk/app-release.apk`
4. `minSdk = 26`. Emulators report `UNAVAILABLE` and are used only for the
   unsupported-state shot.

## App Check

App Check uses the debug provider in debug builds only. Release builds, including
the APK built with `flutter build apk --release` above, use Play Integrity.

To verify the debug-token flow, run a debug build instead:

```bash
flutter run
```

On first launch of the debug build, filter logcat for `DebugAppCheckProvider` and
register the printed token at Firebase Console > Security > App Check > Apps >
Manage debug tokens. A 403 in the debug build means the token is not registered.
For the release APK, register the app for Play Integrity instead. **Never commit
the token.**

## First run (under 60 seconds)

1. If the engine pill reads `DOWNLOADABLE`, tap **Download on-device model (~1 GB)** and wait for `AVAILABLE`.
2. Tap **SAMPLE: scam SMS** — no typing required.
3. Tap **Triage**. Observe the `ON DEVICE` badge, verdict, effective mode, and latency.
4. Enable airplane mode, repeat. The local path still works.
5. Open **Local context** and see items labelled "never included in a cloud prompt".
6. Tap **Deep check (cloud)**, read the consent sheet, confirm. Observe `IN CLOUD`
   and the reason explaining that fresh web grounding requires the cloud.
7. Open **Diagnostics** for status, requested/effective mode, source, reason, and error codes.

## Unsupported hardware

`checkStatus()` returns `UNAVAILABLE` and the app states so explicitly. Private
mode blocks instead of leaking data. A supported-device recording is linked in
the submission so the local path remains verifiable.

## Privacy

Message text is never persisted. History stores a keyed HMAC of the text plus
the verdict, capped at 20 entries. Local context items you add are stored
unencrypted in app-private `SharedPreferences` and are excluded from Android
backup. No third-party telemetry SDKs are included.

## Commands

```bash
flutter analyze
flutter test
flutter build apk --release
```
