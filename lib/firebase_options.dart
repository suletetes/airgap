// GENERATED TEMPLATE — replace with real output of:
//   dart pub global activate flutterfire_cli
//   flutterfire configure --project=<your-firebase-project-id> --platforms=android
//
// The values below are placeholders. The app will fail fast at startup with a
// clear message if they are left unchanged. Client OAuth API keys are NOT
// secrets; App Check debug tokens must never be placed in this file.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'AIRGAP is Android-only. Unsupported platform: $defaultTargetPlatform',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'REPLACE_WITH_WEB_API_KEY',
    appId: 'REPLACE_WITH_WEB_APP_ID',
    messagingSenderId: 'REPLACE_WITH_SENDER_ID',
    projectId: 'REPLACE_WITH_PROJECT_ID',
    authDomain: 'REPLACE_WITH_PROJECT_ID.firebaseapp.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REPLACE_WITH_ANDROID_API_KEY',
    appId: 'REPLACE_WITH_ANDROID_APP_ID',
    messagingSenderId: 'REPLACE_WITH_SENDER_ID',
    projectId: 'REPLACE_WITH_PROJECT_ID',
  );

  static bool get isConfigured =>
      android.apiKey != 'REPLACE_WITH_ANDROID_API_KEY' &&
      android.appId != 'REPLACE_WITH_ANDROID_APP_ID' &&
      android.projectId != 'REPLACE_WITH_PROJECT_ID';
}
