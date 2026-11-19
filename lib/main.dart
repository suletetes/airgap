import 'package:airgap/app.dart';
import 'package:airgap/data/app_config.dart';
import 'package:airgap/data/hybrid_ai_bridge.dart';
import 'package:airgap/data/local_context_store.dart';
import 'package:airgap/data/triage_repository.dart';
import 'package:airgap/firebase_options.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: binding);

  if (!DefaultFirebaseOptions.isConfigured) {
    throw StateError(
      'Firebase is not configured. Run: dart pub global activate flutterfire_cli '
      '&& flutterfire configure --project=<your-project-id> --platforms=android',
    );
  }

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Debug attestation only in debug builds. Release builds must use Play Integrity;
  // shipping the debug provider lets unverified devices mint accepted tokens.
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
  );
  await LocalContextStore.instance.load();
  await AppConfig.instance.initialize();

  // Warm the on-device model once so the first verdict is fast. Diagnostics must
  // never prevent the app from rendering: any failure here is non-fatal.
  try {
    final repo = TriageRepository(HybridAiBridge.instance, AppConfig.instance);
    final status = await repo.checkStatus();
    if (status.available) {
      try {
        await repo.warmUp();
      } catch (_) {
        // Warm-up is an optimisation; inference still works without it.
      }
    }
  } catch (e) {
    debugPrint('AIRGAP startup diagnostics unavailable: $e');
  }

  FlutterNativeSplash.remove();
  runApp(const ProviderScope(child: AirgapApp()));
}
