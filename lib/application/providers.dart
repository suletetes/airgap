import 'package:airgap/data/app_config.dart';
import 'package:airgap/data/hybrid_ai_bridge.dart';
import 'package:airgap/data/local_context_store.dart';
import 'package:airgap/data/triage_repository.dart';
import 'package:airgap/domain/hybrid_result.dart';
import 'package:airgap/domain/inference.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

final bridgeProvider = Provider<HybridAiBridge>(
  (ref) => HybridAiBridge.instance,
);
final configProvider = Provider<AppConfig>((ref) => AppConfig.instance);
final repositoryProvider = Provider<TriageRepository>((ref) {
  return TriageRepository(ref.watch(bridgeProvider), ref.watch(configProvider));
});

final modelStatusProvider = FutureProvider<ModelStatus>((ref) {
  return ref.watch(repositoryProvider).checkStatus();
});

final selectedModeProvider =
    NotifierProvider<SelectedModeNotifier, InferenceMode>(
      SelectedModeNotifier.new,
    );

class SelectedModeNotifier extends Notifier<InferenceMode> {
  @override
  InferenceMode build() =>
      InferenceMode.fromWire(ref.watch(configProvider).values['default_mode']);

  void select(InferenceMode mode) => state = mode;
}

final localContextProvider =
    NotifierProvider<LocalContextNotifier, List<String>>(
      LocalContextNotifier.new,
    );

class LocalContextNotifier extends Notifier<List<String>> {
  @override
  // Seed from the store loaded in main() so the home screen never under-reports.
  List<String> build() => List.unmodifiable(LocalContextStore.instance.items);

  Future<void> load() async {
    await LocalContextStore.instance.load();
    state = LocalContextStore.instance.items;
  }

  Future<void> add(String value) async {
    await LocalContextStore.instance.add(value);
    state = LocalContextStore.instance.items;
  }

  Future<void> remove(String value) async {
    await LocalContextStore.instance.remove(value);
    state = LocalContextStore.instance.items;
  }
}

final triageControllerProvider =
    AsyncNotifierProvider<TriageController, HybridResult?>(
      TriageController.new,
    );

class TriageController extends AsyncNotifier<HybridResult?> {
  @override
  Future<HybridResult?> build() async => null;

  Future<void> run({
    required String text,
    required InferenceMode mode,
    required bool deepCheck,
    required bool consentGranted,
  }) async {
    // Ignore a second trigger while a verdict is in flight. Without this guard
    // a rapid Deep Check tap can overwrite the first result and double-write history.
    if (state.isLoading) return;
    debugPrint(
      'AIRGAP run start requested=${mode.wireValue} deepCheck=$deepCheck '
      'textLen=${text.length}',
    );
    state = const AsyncValue<HybridResult?>.loading();
    try {
      final result = await ref
          .read(repositoryProvider)
          .run(
            text: text,
            requestedMode: mode,
            deepCheck: deepCheck,
            consentGranted: consentGranted,
          );
      debugPrint(
        'AIRGAP run ok source=${result.source.name} '
        'effective=${result.effectiveMode.wireValue} '
        'transmitted=${result.transmitted.name} latency=${result.latencyMs}ms',
      );
      // Publish the verdict first: a storage failure must never discard a valid result.
      state = AsyncValue<HybridResult?>.data(result);
      try {
        await ref.read(repositoryProvider).saveHashed(text, result);
      } catch (_) {
        // History is best-effort; never surface a storage error as an inference error.
      }
    } catch (e, stack) {
      final code = e is HybridBridgeException ? e.code : null;
      debugPrint('AIRGAP run error code=$code type=${e.runtimeType}');
      state = AsyncValue<HybridResult?>.error(e, stack);
    }
  }

  void clear() => state = const AsyncData<HybridResult?>(null);
}
