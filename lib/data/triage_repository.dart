import 'dart:convert';
import 'dart:math';

import 'package:airgap/data/app_check_state.dart';
import 'package:airgap/data/app_config.dart';
import 'package:airgap/data/hybrid_ai_bridge.dart';
import 'package:airgap/data/local_context_store.dart';
import 'package:airgap/domain/hybrid_result.dart';
import 'package:airgap/domain/inference.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

class TriageRepository {
  TriageRepository(this._bridge, this._config);

  final HybridAiBridge _bridge;
  final AppConfig _config;
  static const _historyKey = 'airgap.history.v1';
  static const _historySaltKey = 'airgap.history.salt.v1';
  static const _maxEstimate =
      3600; // max estimated tokens; estimate = length ~/ 4
  static const _busyDelays = [250, 500, 1000, 2000];

  Future<ModelStatus> checkStatus() => _bridge.checkStatus();
  Future<ModelStatus> downloadModel() => _bridge.downloadModel();

  Future<void> warmUp() => _bridge.warmUp(
    cloudModelName: _config.cloudModelName,
    onDeviceCategory: _config.onDeviceCategory,
  );

  /// FR-23/FR-24: inputs the on-device model cannot serve are forced to cloud.
  ///
  /// NEVER rewrite ONLY_ON_DEVICE to a cloud mode. That mode is an explicit
  /// "never transmit" instruction. Oversized input must be refused instead.
  InferenceMode resolveMode(
    InferenceMode requested,
    String text,
    bool deepCheck,
  ) {
    if (deepCheck) {
      if (requested == InferenceMode.onlyOnDevice) {
        debugPrint('AIRGAP resolveMode refused deep check in private mode');
        throw const InferencePolicyException(
          'Deep check cannot run in a private-only mode. Nothing was transmitted.',
          'PRIVATE_MODE_DEEP_CHECK',
        );
      }
      if (!_config.deepCheckEnabled) {
        throw const InferencePolicyException(
          'Deep check is disabled by remote configuration.',
          'DEEP_CHECK_DISABLED',
        );
      }
      debugPrint('AIRGAP resolveMode deepCheck -> ONLY_IN_CLOUD');
      return InferenceMode.onlyInCloud;
    }
    final estimatedTokens = text.length ~/ 4;
    if (estimatedTokens > _maxEstimate) {
      if (requested == InferenceMode.onlyOnDevice) {
        debugPrint(
          'AIRGAP resolveMode refused oversized private input tokens=$estimatedTokens',
        );
        throw const InferencePolicyException(
          'This message is too long for on-device inference. Nothing was transmitted.',
          'ON_DEVICE_TOO_LONG',
        );
      }
      debugPrint(
        'AIRGAP resolveMode oversized input -> ONLY_IN_CLOUD tokens=$estimatedTokens',
      );
      return InferenceMode.onlyInCloud;
    }
    debugPrint(
      'AIRGAP resolveMode requested=${requested.wireValue} tokens=$estimatedTokens',
    );
    return requested;
  }

  Future<HybridResult> run({
    required String text,
    required InferenceMode requestedMode,
    required bool deepCheck,
    required bool consentGranted,
  }) async {
    final mode = resolveMode(requestedMode, text, deepCheck);
    if (mode.canReachCloud && !AppCheckState.activated) {
      throw const InferencePolicyException(
        'App Check is not ready. Restart the app before using a cloud policy.',
        'APP_CHECK_NOT_READY',
      );
    }
    // Private context has no place in a cloud-only call. Do not even send it
    // across the bridge in that case.
    final context = mode == InferenceMode.onlyInCloud
        ? const <String>[]
        : LocalContextStore.instance.items;

    for (var attempt = 0; attempt <= _busyDelays.length; attempt++) {
      try {
        return await _bridge.generate(
          text: text,
          mode: mode,
          requestedMode: requestedMode,
          localContext: context,
          deepCheck: deepCheck,
          consentGranted: consentGranted,
          cloudModelName: _config.cloudModelName,
          onDeviceCategory: _config.onDeviceCategory,
          promptVersion: _config.promptVersion,
        );
      } on HybridBridgeException catch (e) {
        // Only a private local call is safe to retry. Retrying a cloud call
        // can transmit the full text twice while the receipt reports one call.
        final retryable =
            e.code == 'BUSY' && mode == InferenceMode.onlyOnDevice;
        if (!retryable || attempt == _busyDelays.length) rethrow;
        debugPrint(
          'AIRGAP generate BUSY retry ${attempt + 1}/${_busyDelays.length} '
          'in ${_busyDelays[attempt]}ms',
        );
        await Future<void>.delayed(
          Duration(milliseconds: _busyDelays[attempt]),
        );
      }
    }
    throw StateError('Unreachable');
  }

  Future<List<String>> history() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_historyKey) ?? const [];
  }

  /// Stores only a keyed HMAC and the structured verdict. No raw input is
  /// persisted. A per-install key makes the digest resistant to dictionary
  /// attacks on short, guessable messages.
  Future<void> saveHashed(String input, HybridResult result) async {
    final prefs = await SharedPreferences.getInstance();
    var key = prefs.getString(_historySaltKey);
    if (key == null) {
      key = base64Url.encode(
        List<int>.generate(32, (_) => Random.secure().nextInt(256)),
      );
      await prefs.setString(_historySaltKey, key);
    }
    final hash = Hmac(
      sha256,
      utf8.encode(key),
    ).convert(utf8.encode(input)).toString();
    final entry = jsonEncode({
      'h': hash,
      'r': result.verdict.risk,
      's': result.source.name,
      'm': result.effectiveMode.wireValue,
      't': DateTime.now().toIso8601String(),
    });
    final current = prefs.getStringList(_historyKey) ?? <String>[];
    await prefs.setStringList(
      _historyKey,
      [entry, ...current].take(20).toList(),
    );
  }
}
