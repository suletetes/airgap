import 'package:airgap/design/app_tokens.dart';
import 'package:flutter/material.dart';

Future<bool?> showConsentSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppTokens.surfaceElevated,
    isScrollControlled: true,
    builder: (context) => Padding(
      padding: const EdgeInsets.all(AppTokens.space24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Deep check uses the cloud', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppTokens.space16),
          const Text(
            'Deep check sends the message text to Google\'s cloud model for fresh, '
            'web-grounded threat intelligence. Local-context items are NOT sent. '
            'You can cancel without any network request.',
          ),
          const SizedBox(height: AppTokens.space24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Confirm'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
