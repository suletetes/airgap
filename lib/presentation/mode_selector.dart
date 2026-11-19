import 'package:airgap/design/app_tokens.dart';
import 'package:airgap/domain/inference.dart';
import 'package:flutter/material.dart';

class ModeSelector extends StatelessWidget {
  const ModeSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final InferenceMode selected;
  final ValueChanged<InferenceMode> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('INFERENCE POLICY', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppTokens.space8),
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space8,
          children: [
            for (final mode in InferenceMode.values)
              SizedBox(
                height: AppTokens.touchTarget,
                child: ChoiceChip(
                  label: Text(mode.name.replaceAll('In', ' In ').toUpperCase()),
                  selected: mode == selected,
                  onSelected: (_) => onSelected(mode),
                  tooltip: mode.description,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.space4),
        Text(selected.description, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
