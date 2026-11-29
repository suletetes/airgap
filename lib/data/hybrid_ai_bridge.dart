import 'package:airgap/domain/hybrid_result.dart';
import 'package:airgap/domain/inference.dart';
import 'package:airgap/domain/verdict.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';

/// Typed, strongly-shaped bridge to the native Firebase AI Logic implementation.
///
/// This hand-written implementation mirrors the logical contract in
/// `pigeons/hybrid_ai.dart`, but the wire format is a flat MethodChannel
/// argument map, not a generated Pigeon codec. Keep both sides in sync. If
/// codegen is enabled later, regenerate Dart and Kotlin together and replace
/// the body with `HybridAiApi()` while keeping this class as the single call site.
class HybridAiBridge {
  static const _channel = MethodChannel('com.airgap.airgap/hybrid_ai');
  static final HybridAiBridge instance = HybridAiBridge._();
  HybridAiBridge._();

  Future<ModelStatus> checkStatus() async {
    final map = await _invokeMap('checkStatus');
    return ModelStatus(
      status: _requiredString(map, 'status'),
      message: _requiredString(map, 'message'),
      available: map?['available'] as bool? ?? false,
    );
  }

  Future<ModelStatus> downloadModel() async {
    final map = await _invokeMap('downloadModel');
    return ModelStatus(
      status: _requiredString(map, 'status'),
      message: _requiredString(map, 'message'),
      available: map?['available'] as bool? ?? false,
    );
  }

  Future<Map<String?, bool?>> warmUp({
    required String cloudModelName,
    required String onDeviceCategory,
  }) async {
    final map = await _invokeMap('warmUp', {
      'cloudModelName': cloudModelName,
      'onDeviceCategory': onDeviceCategory,
    });
    return map?.map(
          (key, value) => MapEntry<String?, bool?>(key, value as bool?),
        ) ??
        <String?, bool?>{};
  }

  Future<HybridResult> generate({
    required String text,
    required InferenceMode mode,
    required InferenceMode requestedMode,
    required List<String> localContext,
    required bool deepCheck,
    required bool consentGranted,
    required String cloudModelName,
    required String onDeviceCategory,
    required String promptVersion,
  }) async {
    final map = await _invokeMap('generate', {
      'text': text,
      'mode': mode.wireValue,
      'userMode': requestedMode.wireValue,
      'localContext': localContext,
      'deepCheck': deepCheck,
      'consentGranted': consentGranted,
      'cloudModelName': cloudModelName,
      'onDeviceCategory': onDeviceCategory,
      'promptVersion': promptVersion,
    });
    if (map == null) {
      throw const HybridBridgeException(
        'Native bridge returned null',
        code: 'BAD_REPLY',
      );
    }
    // The native reply is authoritative. Never override the transmission
    // claim with a locally derived value: that could produce a false receipt.
    final transmitted = _transmittedFor(map);
    final sources = (map['groundingSources'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList(growable: false);
    final effectiveWire = map['effectiveMode'] as String?;
    if (effectiveWire == null) {
      throw const HybridBridgeException(
        'Bridge reply is missing "effectiveMode".',
        code: 'BAD_REPLY',
      );
    }
    return HybridResult(
      verdict: Verdict.fromJsonString(_requiredString(map, 'verdictJson')),
      source: sourceFromWire(_requiredString(map, 'source')),
      requestedMode: _modeFrom(map, 'requestedMode'),
      effectiveMode: _modeFrom(map, 'effectiveMode'),
      modelName: map['modelName'] as String? ?? '',
      latencyMs: map['latencyMs'] as int? ?? 0,
      transmitted: transmitted,
      fallbackReason: map['fallbackReason'] as String? ?? 'Reason unavailable',
      deviceStatus: map['deviceStatus'] as String? ?? 'UNKNOWN',
      groundingSources: sources,
    );
  }

  static String _requiredString(Map<String, dynamic>? map, String key) {
    final value = map?[key];
    if (value is! String || value.isEmpty) {
      throw HybridBridgeException(
        'Bridge reply is missing "$key".',
        code: 'BAD_REPLY',
      );
    }
    return value;
  }

  static InferenceMode _modeFrom(Map<String, dynamic> map, String key) {
    final mode = InferenceMode.maybeFromWire(map[key] as String?);
    if (mode == null) {
      throw HybridBridgeException(
        'Bridge reply has an unrecognised $key.',
        code: 'BAD_REPLY',
      );
    }
    return mode;
  }

  static TransmittedData _transmittedFor(Map<String, dynamic> map) {
    return switch (map['transmitted'] as String?) {
      'NOTHING' => TransmittedData.nothing,
      'FULL TEXT' => TransmittedData.fullText,
      'CLOUD ATTEMPTED' => TransmittedData.cloudAttemptedFullText,
      _ => throw const HybridBridgeException(
        'Bridge reply has an unrecognised transmission status.',
        code: 'BAD_REPLY',
      ),
    };
  }

  static const _callTimeout = Duration(seconds: 25);
  static const _downloadTimeout = Duration(minutes: 10);

  Future<Map<String, dynamic>?> _invokeMap(
    String method, [
    Object? arguments,
  ]) async {
    final timeout = method == 'downloadModel' ? _downloadTimeout : _callTimeout;
    debugPrint('AIRGAP bridge call $method');
    try {
      final raw = await _channel
          .invokeMethod<dynamic>(method, arguments)
          .timeout(
            timeout,
            onTimeout: () {
              debugPrint(
                'AIRGAP bridge timeout $method after ${timeout.inMilliseconds}ms',
              );
              throw const HybridBridgeException(
                'The model took too long to answer.',
                code: 'TIMEOUT',
              );
            },
          );
      if (raw == null) return null;
      return Map<String, dynamic>.from(raw as Map);
    } on PlatformException catch (e) {
      debugPrint('AIRGAP bridge error $method code=${e.code}');
      throw HybridBridgeException(e.message ?? 'Native error', code: e.code);
    } on MissingPluginException {
      debugPrint('AIRGAP bridge missing $method');
      throw const HybridBridgeException(
        'Native AI bridge not registered. Rebuild the app after Gradle changes.',
        code: 'BRIDGE_MISSING',
      );
    }
  }
}

class ModelStatus {
  const ModelStatus({
    required this.status,
    required this.message,
    required this.available,
  });

  final String status;
  final String message;
  final bool available;
}

class HybridBridgeException implements Exception {
  const HybridBridgeException(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => code == null ? message : '$code: $message';
}
