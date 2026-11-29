import 'package:airgap/data/hybrid_ai_bridge.dart';
import 'package:airgap/domain/inference.dart';

/// Maps bridge/native failures to honest, actionable user-facing text.
///
/// Never show raw exception strings: they leak internal codes and give the user
/// nothing they can do next. Every branch ends with a concrete next step.
String friendlyError(Object error) {
  if (error is InferencePolicyException) {
    return switch (error.code) {
      'ON_DEVICE_TOO_LONG' =>
        'This message is too long for on-device inference. Nothing was transmitted. '
            'Shorten it or choose an inference mode that allows the cloud.',
      'DEEP_CHECK_DISABLED' => 'Deep check is disabled by configuration.',
      'PRIVATE_MODE_DEEP_CHECK' =>
        'Deep check cannot run in a private-only mode. Nothing was transmitted.',
      'APP_CHECK_NOT_READY' =>
        'App Check is not ready. Restart the app before using a cloud policy.',
      'CONSENT_REQUIRED' =>
        'Confirm the cloud disclosure before running deep check.',
      _ => 'This request is not allowed by the current privacy policy.',
    };
  }
  if (error is HybridBridgeException) {
    return switch (error.code) {
      'TIMEOUT' =>
        'The model took too long to answer. Check your connection or try again.',
      'BUSY' =>
        'The model is busy with another request. Wait a moment and try again.',
      'UNSUPPORTED' =>
        'On-device inference is unavailable on this device. Nothing was transmitted. '
            'Choose another inference mode.',
      'SERVICE_UNAVAILABLE' =>
        'The AI service is temporarily unavailable. Try again shortly.',
      'QUOTA' =>
        'The cloud model quota is exhausted. Use an on-device mode or retry later.',
      'APP_CHECK' =>
        'App Check rejected this device. Register the debug token in the Firebase '
            'Console, then retry.',
      'BRIDGE_MISSING' =>
        'The native AI bridge is not registered. Rebuild the app.',
      'AICORE' =>
        'The device AI service is unavailable. Wait a moment and retry.',
      'INVALID_INPUT' => 'Enter a message to analyse.',
      'NO_VERDICT' =>
        'The model did not return a structured answer. Try again.',
      'BAD_REPLY' =>
        'The native bridge returned an incomplete reply. Try again.',
      _ => 'The AI service could not complete the request. Try again.',
    };
  }
  return 'Something went wrong. Please try again.';
}
