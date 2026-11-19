import 'package:airgap/domain/hybrid_result.dart';
import 'package:airgap/domain/inference.dart';
import 'package:airgap/domain/verdict.dart';
import 'package:flutter/services.dart';

/// Typed, strongly-shaped bridge to the native Firebase AI Logic implementation.
///
/// This hand-written implementation is API-compatible with the Pigeon interface
/// in `pigeons/hybrid_ai.dart`. Once `dart run pigeon` is executed, replace the
/// body with `HybridAiApi()` while keeping this class as the single call site.
class HybridAiBridge {
  static const _channel = MethodChannel('com.airgap.airgap/hybrid_ai');
  static final HybridAiBridge instance = HybridAiBridge._();
  HybridAiBridge._();

  Future<ModelStatus> checkStatus() async {
    final map = await _invokeMap('checkStatus');
    return ModelStatus(
      status: map?['status'] as String? ?? 'UNKNOWN',
      message: map?['message'] as String? ?? 'Bridge returned no status',
      warm: map?['warm'] as bool? ?? false,
    );
  }

  Future<ModelStatus> downloadModel() async {
    final map = await _invokeMap('downloadModel');
    return ModelStatus(
      status: map?['status'] as String? ?? 'UNKNOWN',
      message: map?['message'] as String? ?? 'Bridge returned no status',
      warm: map?['warm'] as bool? ?? false,
    );
  }

  Future<void> warmUp({
    required String cloudModelName,
    required String onDeviceCategory,
  }) async {
    await _invokeMap('warmUp', {
      'cloudModelName': cloudModelName,
      'onDeviceCategory': onDeviceCategory,
    });
  }

  Future<HybridResult> generate({
    required String text,
    required InferenceMode mode,
    required InferenceMode requestedMode,
    required List<String> localContext,
    required bool deepCheck,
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
      'cloudModelName': cloudModelName,
      'onDeviceCategory': onDeviceCategory,
      'promptVersion': promptVersion,
    });
    if (map == null) {
      throw const HybridBridgeException('Native bridge returned null');
    }
    final transmitted = _transmittedFor(mode, map);
    final sources = (map['groundingSources'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList(growable: false);
    return HybridResult(
      verdict: Verdict.fromJsonString(map['verdictJson'] as String? ?? '{}'),
      source: sourceFromWire(map['source'] as String?),
      requestedMode: InferenceMode.fromWire(map['requestedMode'] as String?),
      effectiveMode: InferenceMode.fromWire(
        map['effectiveMode'] as String? ?? map['requestedMode'] as String?,
      ),
      modelName: map['modelName'] as String? ?? '',
      latencyMs: map['latencyMs'] as int? ?? 0,
      transmitted: transmitted,
      fallbackReason:
          map['fallbackReason'] as String? ?? 'Reason unavailable',
      deviceStatus: map['deviceStatus'] as String? ?? 'UNKNOWN',
      groundingSources: sources,
    );
  }

  static TransmittedData _transmittedFor(
    InferenceMode mode,
    Map<String, dynamic> map,
  ) {
    if (mode == InferenceMode.onlyOnDevice ||
        (map['transmitted'] as String?) == 'NOTHING') {
      return TransmittedData.nothing;
    }
    if ((map['transmitted'] as String?) == 'REDACTED SUMMARY') {
      return TransmittedData.redactedSummary;
    }
    return TransmittedData.fullText;
  }

  static const _callTimeout = Duration(seconds: 25);

  Future<Map<String, dynamic>?> _invokeMap(
    String method, [
    Object? arguments,
  ]) async {
    try {
      final raw = await _channel.invokeMethod<dynamic>(method, arguments).timeout(
        _callTimeout,
        onTimeout: () => throw const HybridBridgeException(
          'The model took too long to answer.',
          code: 'TIMEOUT',
        ),
      );
      if (raw == null) return null;
      return Map<String, dynamic>.from(raw as Map);
    } on PlatformException catch (e) {
      throw HybridBridgeException(
        e.message ?? 'Native error',
        code: e.code,
      );
    } on MissingPluginException {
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
    required this.warm,
  });

  final String status;
  final String message;
  final bool warm;

  bool get available => status == 'AVAILABLE';
}

class HybridBridgeException implements Exception {
  const HybridBridgeException(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => code == null ? message : '$code: $message';
}
