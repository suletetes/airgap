import 'package:airgap/application/providers.dart';
import 'package:airgap/data/app_config.dart';
import 'package:airgap/design/app_tokens.dart';
import 'package:airgap/presentation/errors.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DiagnosticsSheet extends ConsumerWidget {
  const DiagnosticsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(modelStatusProvider);
    final result = ref.watch(triageControllerProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnostics')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: ListView(
            children: [
              _row(
                'Model status',
                status.when(
                  data: (s) =>
                      '${s.status}: ${s.message} (available: ${s.available})',
                  loading: () => 'Checking...',
                  error: (e, _) => 'ERROR: ${friendlyError(e)}',
                ),
              ),
              _row('Requested mode', result?.requestedMode.wireValue ?? '-'),
              _row('Effective mode', result?.effectiveMode.wireValue ?? '-'),
              _row(
                'Effective source',
                result == null ? '-' : result.source.name,
              ),
              _row('Model', result?.modelName ?? '-'),
              _row('Latency', result == null ? '-' : '${result.latencyMs} ms'),
              _row('Reason', result?.fallbackReason ?? '-'),
              _row('Transmitted', result?.transmitted.name ?? '-'),
              _row('Cloud model', AppConfig.instance.cloudModelName),
              _row('On-device category', AppConfig.instance.onDeviceCategory),
              _row('Prompt version', AppConfig.instance.promptVersion),
              _row(
                'Deep check',
                AppConfig.instance.deepCheckEnabled ? 'enabled' : 'disabled',
              ),
              const SizedBox(height: AppTokens.space24),
              Text(
                kDebugMode
                    ? 'App Check: DEBUG provider. If you see APP_CHECK errors, '
                          'register the token printed in logcat at Firebase Console > '
                          'App Check > Apps > Manage debug tokens.'
                    : 'App Check: PLAY INTEGRITY provider. Ensure this app is '
                          'registered in the Firebase Console and enforcement is enabled.',
                style: const TextStyle(
                  color: AppTokens.secondaryText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: AppTokens.space12),
    child: Text(
      '$label: $value',
      style: const TextStyle(
        fontFamily: 'monospace',
        color: AppTokens.primaryText,
        fontSize: 12,
      ),
    ),
  );
}
