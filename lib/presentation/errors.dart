import 'package:airgap/data/hybrid_ai_bridge.dart';

/// Maps bridge/native failures to honest, actionable user-facing text.
///
/// Never show raw exception strings: they leak internal codes and give the user
/// nothing they can do next. Every branch ends with a concrete next step.
String friendlyError(Object error) {
  if (error is HybridBridgeException) {
    return switch (error.code) {
      'TIMEOUT' =>
        'The model took too long to answer. Check your connection or try again.',
      'UNSUPPORTED' =>
        'On-device inference is unavailable on this device. Nothing was transmitted. '
            'Choose another inference mode.',
      'QUOTA' =>
        'The cloud model quota is exhausted. Use an on-device mode or retry later.',
      'APP_CHECK' =>
        'App Check rejected this device. Register the debug token in the Firebase '
            'Console, then retry.',
      'BRIDGE_MISSING' => 'The native AI bridge is not registered. Rebuild the app.',
      'AICORE' => 'The device AI service is unavailable. Wait a moment and retry.',
      'INVALID_INPUT' => 'Enter a message to analyse.',
      _ => error.message,
    };
  }
  return 'Something went wrong. Please try again.';
}
