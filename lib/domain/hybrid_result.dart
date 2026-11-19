import 'package:airgap/domain/inference.dart';
import 'package:airgap/domain/verdict.dart';

/// A verdict plus its data-boundary receipt. This is the product's core artefact.
class HybridResult {
  const HybridResult({
    required this.verdict,
    required this.source,
    required this.requestedMode,
    required this.effectiveMode,
    required this.modelName,
    required this.latencyMs,
    required this.transmitted,
    required this.fallbackReason,
    required this.deviceStatus,
    required this.groundingSources,
  });

  final Verdict verdict;
  final InferenceSource source;
  final InferenceMode requestedMode;
  final InferenceMode effectiveMode;
  final String modelName;
  final int latencyMs;
  final TransmittedData transmitted;
  final String fallbackReason;
  final String deviceStatus;
  final List<String> groundingSources;

  /// True only when the receipt proves a local-only execution.
  bool get isPrivate =>
      transmitted == TransmittedData.nothing &&
      source == InferenceSource.onDevice;
}
