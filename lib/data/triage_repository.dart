import 'dart:async';
import 'dart:convert';

import 'package:airgap/data/app_config.dart';
import 'package:airgap/data/hybrid_ai_bridge.dart';
import 'package:airgap/data/local_context_store.dart';
import 'package:airgap/domain/hybrid_result.dart';
import 'package:airgap/domain/inference.dart';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TriageRepository {
  TriageRepository(this._bridge, this._config);

  final HybridAiBridge _bridge;
  final AppConfig _config;
  static const _historyKey = 'airgap.history.v1';
  static const _maxEstimate = 3600; // conservative chars/4 estimate
  static const _busyDelays = [250, 500, 1000, 2000];

  Future<ModelStatus> checkStatus() => _bridge.checkStatus();
  Future<ModelStatus> downloadModel() => _bridge.downloadModel();

  Future<void> warmUp() => _bridge.warmUp(
        cloudModelName: _config.cloudModelName,
        onDeviceCategory: _config.onDeviceCategory,
      );

  /// FR-23/FR-24: inputs the on-device model cannot serve are forced to cloud.
  InferenceMode resolveMode(InferenceMode requested, String text, bool deepCheck) {
    if (deepCheck) {
      if (!_config.deepCheckEnabled) {
        throw StateError('Deep check is disabled by remote configuration.');
      }
      return InferenceMode.onlyInCloud;
    }
    final estimatedTokens = text.length ~/ 4;
    if (estimatedTokens > _maxEstimate) return InferenceMode.onlyInCloud;
    return requested;
  }

  Future<HybridResult> run({
    required String text,
    required InferenceMode requestedMode,
    required bool deepCheck,
  }) async {
    final mode = resolveMode(requestedMode, text, deepCheck);
    final context = LocalContextStore.instance.items;

    for (var attempt = 0; attempt <= _busyDelays.length; attempt++) {
      try {
        return await _bridge.generate(
          text: text,
          mode: mode,
          requestedMode: requestedMode,
          localContext: context,
          deepCheck: deepCheck,
          cloudModelName: _config.cloudModelName,
          onDeviceCategory: _config.onDeviceCategory,
          promptVersion: _config.promptVersion,
        );
      } on HybridBridgeException catch (e) {
        if (e.code != 'BUSY' || attempt == _busyDelays.length) rethrow;
        await Future<void>.delayed(Duration(milliseconds: _busyDelays[attempt]));
      }
    }
    throw StateError('Unreachable');
  }

  Future<List<String>> history() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_historyKey) ?? const [];
  }

  /// Stores only a hash and the structured verdict. No raw input is persisted.
  Future<void> saveHashed(String input, HybridResult result) async {
    final hash = sha256.convert(utf8.encode(input)).toString();
    final entry = jsonEncode({
      'h': hash,
      'r': result.verdict.risk,
      's': result.source.name,
      'm': result.effectiveMode.wireValue,
      't': DateTime.now().toIso8601String(),
    });
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_historyKey) ?? <String>[];
    await prefs.setStringList(_historyKey, [entry, ...current].take(20).toList());
  }
}
