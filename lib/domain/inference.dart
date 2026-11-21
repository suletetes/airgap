/// Inference modes exposed by the native Firebase AI Logic SDK.
/// These map directly to `com.google.firebase.ai.InferenceMode`.
enum InferenceMode {
  preferOnDevice('PREFER_ON_DEVICE'),
  onlyOnDevice('ONLY_ON_DEVICE'),
  preferInCloud('PREFER_IN_CLOUD'),
  onlyInCloud('ONLY_IN_CLOUD');

  const InferenceMode(this.wireValue);
  final String wireValue;

  static InferenceMode fromWire(String? value) {
    return InferenceMode.values.firstWhere(
      (m) => m.wireValue == value,
      orElse: () => InferenceMode.preferOnDevice,
    );
  }

  String get description => switch (this) {
    InferenceMode.preferOnDevice => 'Local first, cloud if unsupported',
    InferenceMode.onlyOnDevice => 'Never transmit — block if unavailable',
    InferenceMode.preferInCloud => 'Cloud first, local when offline',
    InferenceMode.onlyInCloud => 'Cloud only — grounded deep check',
  };
}

/// The engine that actually answered. Mirrors `response.inferenceSource`.
enum InferenceSource { onDevice, inCloud, unknown }

InferenceSource sourceFromWire(String? value) => switch (value) {
  'ON_DEVICE' => InferenceSource.onDevice,
  'IN_CLOUD' => InferenceSource.inCloud,
  _ => InferenceSource.unknown,
};

String sourceLabel(InferenceSource source) => switch (source) {
  InferenceSource.onDevice => 'ON DEVICE',
  InferenceSource.inCloud => 'IN CLOUD',
  InferenceSource.unknown => 'UNKNOWN',
};

/// Honest description of what was transmitted for a single request.
enum TransmittedData { nothing, fullText }

String transmittedLabel(TransmittedData data) => switch (data) {
  TransmittedData.nothing => 'NOTHING',
  TransmittedData.fullText => 'FULL TEXT',
};

/// A request that is rejected by the privacy policy before any bridge call.
///
/// These are not bridge failures. They are deliberate refusals, so they carry
/// their own codes and never reach the native layer.
class InferencePolicyException implements Exception {
  const InferencePolicyException(this.message, this.code);

  final String message;
  final String code;

  @override
  String toString() => '$code: $message';
}
