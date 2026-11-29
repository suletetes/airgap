import 'package:airgap/app.dart';
import 'package:airgap/data/app_check_state.dart';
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

  try {
    if (!DefaultFirebaseOptions.isConfigured) {
      throw StateError(
        'Firebase is not configured. Run: dart pub global activate flutterfire_cli '
        '&& flutterfire configure --project=<your-project-id> --platforms=android',
      );
    }

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint(
      'AIRGAP Firebase initialized: ${DefaultFirebaseOptions.currentPlatform.projectId}',
    );
    // Debug attestation only in debug builds. Release builds must use Play Integrity;
    // shipping the debug provider lets unverified devices mint accepted tokens.
    // A stable token passed with --dart-define survives reinstalls. Without it the
    // SDK mints a new UUID on every install and that token must be registered again.
    const debugToken = String.fromEnvironment('AIRGAP_APP_CHECK_DEBUG_TOKEN');
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? AndroidDebugProvider(
                debugToken: debugToken.isEmpty ? null : debugToken,
              )
            : const AndroidPlayIntegrityProvider(),
      );
      AppCheckState.activated = true;
      debugPrint(
        'AIRGAP App Check activated: '
        '${kDebugMode ? "debug provider" : "Play Integrity"}, '
        'stable token ${debugToken.isEmpty ? "not supplied" : "supplied"}.',
      );
    } catch (e) {
      // Logged separately: a silent failure here lets cloud calls run unattested
      // and surface later as a misleading QUOTA or AI_ERROR card.
      AppCheckState.activated = false;
      debugPrint('AIRGAP App Check activation FAILED: $e');
    }

    // Persistence failures must not strand the user on the splash screen.
    try {
      await LocalContextStore.instance.load();
      await AppConfig.instance.initialize();
      debugPrint('AIRGAP config loaded: ${AppConfig.instance.values}');
    } catch (e) {
      debugPrint('AIRGAP local settings unavailable: $e');
    }

    // Warm the on-device model once so the first verdict is fast. Diagnostics must
    // never prevent the app from rendering: any failure here is non-fatal.
    try {
      final repo = TriageRepository(
        HybridAiBridge.instance,
        AppConfig.instance,
      );
      final status = await repo.checkStatus();
      debugPrint(
        'AIRGAP startup model status: ${status.status} / ${status.message}',
      );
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
  } catch (e) {
    // Configuration or Firebase failures are logged, but the UI still renders
    // so the user sees an actionable status instead of a blank screen.
    debugPrint('AIRGAP startup failed: $e');
  } finally {
    FlutterNativeSplash.remove();
  }

  runApp(const ProviderScope(child: AirgapApp()));
}
