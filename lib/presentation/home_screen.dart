import 'package:airgap/application/providers.dart';
import 'package:airgap/data/hybrid_ai_bridge.dart';
import 'package:airgap/design/app_tokens.dart';
import 'package:airgap/domain/inference.dart';
import 'package:airgap/presentation/consent_sheet.dart';
import 'package:airgap/presentation/errors.dart';
import 'package:airgap/presentation/mode_selector.dart';
import 'package:airgap/presentation/receipt_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

const scamSample =
    'Your package could not be delivered. Confirm your card number '
    'at http://bit.ly/xyz to avoid a \$40 fee.';
const legitimateSample =
    'Hi, your package is scheduled for delivery tomorrow '
    'between 10am and 2pm. No action is needed.';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _controller = TextEditingController();
  bool _downloading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(modelStatusProvider);
    final mode = ref.watch(selectedModeProvider);
    final triage = ref.watch(triageControllerProvider);
    final contextItems = ref.watch(localContextProvider);
    final config = ref.watch(configProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AIRGAP'),
        actions: [
          IconButton(
            tooltip: 'Local context',
            icon: const Icon(Icons.lock_outline),
            onPressed: () => context.go('/context'),
          ),
          IconButton(
            tooltip: 'Diagnostics',
            icon: const Icon(Icons.tune),
            onPressed: () => context.go('/diagnostics'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _EnginePill(
                status: status,
                downloading: _downloading,
                onDownload: () async {
                  if (_downloading) return;
                  setState(() => _downloading = true);
                  try {
                    await ref.read(repositoryProvider).downloadModel();
                    ref.invalidate(modelStatusProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('On-device model ready.')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
                    }
                  } finally {
                    if (mounted) setState(() => _downloading = false);
                  }
                },
              ),
              const SizedBox(height: AppTokens.space24),
              Text(
                'PRIVATE INFERENCE BOUNDARY',
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: AppTokens.space8),
              const Text(
                'Private context stays on your device. Every answer shows where '
                'it ran and what was transmitted.',
              ),
              const SizedBox(height: AppTokens.space24),
              TextField(
                controller: _controller,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Message to analyse',
                  hintText: 'Paste a message or load a sample below',
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              Wrap(
                spacing: AppTokens.space8,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        setState(() => _controller.text = scamSample),
                    child: const Text('SAMPLE: scam SMS'),
                  ),
                  OutlinedButton(
                    onPressed: () =>
                        setState(() => _controller.text = legitimateSample),
                    child: const Text('SAMPLE: legitimate SMS'),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                'Sample data, not a real message. Local context items: '
                '${contextItems.length} (never included in a cloud prompt).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppTokens.space24),
              ModeSelector(
                selected: mode,
                onSelected: (m) =>
                    ref.read(selectedModeProvider.notifier).select(m),
              ),
              const SizedBox(height: AppTokens.space24),
              SizedBox(
                height: AppTokens.touchTarget,
                child: FilledButton.icon(
                  onPressed: triage.isLoading || _controller.text.trim().isEmpty
                      ? null
                      : () => ref
                            .read(triageControllerProvider.notifier)
                            .run(
                              text: _controller.text.trim(),
                              mode: mode,
                              deepCheck: false,
                              consentGranted: false,
                            ),
                  icon: const Icon(Icons.shield_outlined),
                  label: Text(
                    triage.isLoading ? 'Checking on-device model…' : 'Triage',
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              if (triage.hasError)
                _ErrorCard(message: friendlyError(triage.error!))
              else if (triage.value != null)
                ReceiptCard(result: triage.value!),
              if (config.deepCheckEnabled &&
                  mode != InferenceMode.onlyOnDevice &&
                  !triage.isLoading &&
                  _controller.text.trim().isNotEmpty) ...[
                const SizedBox(height: AppTokens.space12),
                SizedBox(
                  height: AppTokens.touchTarget,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.cloud_outlined),
                    label: const Text('Deep check (cloud)'),
                    onPressed: () async {
                      final agreed = await showConsentSheet(context);
                      if (agreed != true || !mounted) return;
                      await ref
                          .read(triageControllerProvider.notifier)
                          .run(
                            text: _controller.text.trim(),
                            mode: InferenceMode.onlyInCloud,
                            deepCheck: true,
                            consentGranted: true,
                          );
                    },
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.space32),
            ],
          ),
        ),
      ),
    );
  }
}

class _EnginePill extends StatelessWidget {
  const _EnginePill({
    required this.status,
    required this.onDownload,
    required this.downloading,
  });

  final AsyncValue<ModelStatus> status;
  final Future<void> Function() onDownload;
  final bool downloading;

  @override
  Widget build(BuildContext context) {
    return status.when(
      data: (s) {
        final color = s.available ? AppTokens.onDevice : AppTokens.unavailable;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: 'On-device model ${s.status}',
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  border: Border.all(color: color),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.memory, size: 16, color: color),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'ON-DEVICE MODEL: ${s.status}',
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (s.status == 'DOWNLOADABLE') ...[
              const SizedBox(height: AppTokens.space8),
              OutlinedButton.icon(
                icon: const Icon(Icons.download),
                label: Text(
                  downloading
                      ? 'Downloading model…'
                      : 'Download on-device model (~1 GB)',
                ),
                onPressed: downloading ? null : onDownload,
              ),
            ],
          ],
        );
      },
      loading: () => const Text('Checking on-device model…'),
      error: (e, _) => Semantics(
        liveRegion: true,
        child: Text(
          friendlyError(e),
          style: const TextStyle(color: AppTokens.blocked, fontSize: 12),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Semantics(
          liveRegion: true,
          child: Text(
            message,
            style: const TextStyle(color: AppTokens.blocked),
          ),
        ),
      ),
    );
  }
}
