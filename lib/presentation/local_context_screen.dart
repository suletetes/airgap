import 'package:airgap/application/providers.dart';
import 'package:airgap/design/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LocalContextScreen extends ConsumerStatefulWidget {
  const LocalContextScreen({super.key});

  @override
  ConsumerState<LocalContextScreen> createState() => _LocalContextScreenState();
}

class _LocalContextScreenState extends ConsumerState<LocalContextScreen> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Rebuild while typing so the Add button's disabled state stays accurate.
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
    Future<void>.microtask(() => ref.read(localContextProvider.notifier).load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(localContextProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Local context')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'These items are used only by the on-device model. '
                'They are not included in any cloud prompt.',
              ),
              const SizedBox(height: AppTokens.space16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        labelText: 'Known sender, courier, prior report',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  SizedBox(
                    height: AppTokens.touchTarget,
                    child: FilledButton(
                      onPressed: _controller.text.trim().isEmpty
                          ? null
                          : () async {
                        await ref
                            .read(localContextProvider.notifier)
                            .add(_controller.text);
                        _controller.clear();
                      },
                      child: const Text('Add'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space24),
              if (items.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text('No local context yet.'),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return ListTile(
                        leading: const Icon(Icons.lock, color: AppTokens.onDevice),
                        title: Text(item),
                        subtitle: const Text('never included in a cloud prompt'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => ref
                              .read(localContextProvider.notifier)
                              .remove(item),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
