import 'package:airgap/design/app_tokens.dart';
import 'package:airgap/domain/hybrid_result.dart';
import 'package:airgap/domain/inference.dart';
import 'package:flutter/material.dart';

class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.result});

  final HybridResult result;

  @override
  Widget build(BuildContext context) {
    final tone = result.source == InferenceSource.onDevice
        ? AppTokens.onDevice
        : result.source == InferenceSource.inCloud
            ? AppTokens.inCloud
            : AppTokens.unavailable;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SourceBadge(source: result.source),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    result.verdict.risk.replaceAll('_', ' '),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${(result.verdict.confidence * 100).round()}%',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space12),
            Text(result.verdict.reason, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: AppTokens.space8),
            Text(
              'Next: ${result.verdict.nextAction}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Divider(height: AppTokens.space24, color: AppTokens.hairline),
            Text(
              'SENT TO CLOUD: ${transmittedLabel(result.transmitted)}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: tone,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: AppTokens.space12),
            _row('Ran', sourceLabel(result.source)),
            _row('Requested', result.requestedMode.wireValue),
            _row('Effective', result.effectiveMode.wireValue),
            _row('Model', result.modelName),
            _row('Latency', '${result.latencyMs} ms'),
            _row('Why', result.fallbackReason),
            if (result.groundingSources.isNotEmpty)
              _row('Sources', result.groundingSources.join(', ')),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(label, style: const TextStyle(
              color: AppTokens.secondaryText,
              fontSize: 12,
            )),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(
              color: AppTokens.primaryText,
              fontSize: 12,
            )),
          ),
        ],
      ),
    );
  }
}

class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.source});

  final InferenceSource source;

  @override
  Widget build(BuildContext context) {
    final color = source == InferenceSource.onDevice
        ? AppTokens.onDevice
        : source == InferenceSource.inCloud
            ? AppTokens.inCloud
            : AppTokens.unavailable;
    final icon = source == InferenceSource.onDevice
        ? Icons.phone_android
        : source == InferenceSource.inCloud
            ? Icons.cloud
            : Icons.history;
    return Semantics(
      label: 'Inference source ${sourceLabel(source)}',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space8,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              sourceLabel(source),
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
