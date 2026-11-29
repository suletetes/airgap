/// Inference modes exposed by the native Firebase AI Logic SDK.
/// These map directly to `com.google.firebase.ai.InferenceMode`.
enum InferenceMode {
  preferOnDevice('PREFER_ON_DEVICE'),
  onlyOnDevice('ONLY_ON_DEVICE'),
  preferInCloud('PREFER_IN_CLOUD'),
  onlyInCloud('ONLY_IN_CLOUD');

  const InferenceMode(this.wireValue);
  final String wireValue;

  /// Only ONLY_ON_DEVICE is guaranteed never to transmit.
  bool get canReachCloud => this != InferenceMode.onlyOnDevice;

  String get label => switch (this) {
    InferenceMode.preferOnDevice => 'PREFER ON DEVICE',
    InferenceMode.onlyOnDevice => 'ONLY ON DEVICE',
    InferenceMode.preferInCloud => 'PREFER IN CLOUD',
    InferenceMode.onlyInCloud => 'ONLY IN CLOUD',
  };

  /// Returns null for an unknown wire value so callers can fail loudly.
  static InferenceMode? maybeFromWire(String? value) {
    for (final mode in InferenceMode.values) {
      if (mode.wireValue == value) return mode;
    }
    return null;
  }

  static InferenceMode fromWire(String? value) =>
      maybeFromWire(value) ??
      (throw ArgumentError.value(value, 'wireValue', 'Unknown inference mode'));

  String get description => switch (this) {
    InferenceMode.preferOnDevice => 'Local first, cloud if unsupported',
    InferenceMode.onlyOnDevice => 'Never transmit. Block if unavailable',
    InferenceMode.preferInCloud => 'Cloud first, local when offline',
    InferenceMode.onlyInCloud => 'Cloud only. Grounded deep check',
  };
}

/// The engine that actually answered. Mirrors `response.inferenceSource`.
enum InferenceSource { onDevice, inCloud, unknown }

/// The SDK renders the enum as "In Cloud" / "On Device"; older builds send
/// "IN_CLOUD" / "ON_DEVICE". Normalise both so the receipt never lies.
InferenceSource sourceFromWire(String? value) =>
    switch (value?.replaceAll(RegExp(r'[ _-]'), '').toLowerCase()) {
      'ondevice' => InferenceSource.onDevice,
      'incloud' => InferenceSource.inCloud,
      _ => InferenceSource.unknown,
    };

String sourceLabel(InferenceSource source) => switch (source) {
  InferenceSource.onDevice => 'ON DEVICE',
  InferenceSource.inCloud => 'IN CLOUD',
  InferenceSource.unknown => 'UNKNOWN',
};

/// Honest description of what was transmitted for a single request.
enum TransmittedData { nothing, fullText, cloudAttemptedFullText }

String transmittedLabel(TransmittedData data) => switch (data) {
  TransmittedData.nothing => 'NOTHING',
  TransmittedData.fullText => 'FULL TEXT',
  TransmittedData.cloudAttemptedFullText => 'FULL TEXT (cloud attempt failed)',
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
