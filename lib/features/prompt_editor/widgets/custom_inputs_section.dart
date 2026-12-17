import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/custom_input.dart';

class CustomInputsSection extends StatelessWidget {
  const CustomInputsSection({
    super.key,
    required this.inputs,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
  });

  final List<CustomInput> inputs;
  final VoidCallback onAdd;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Extra details such as model, style or aspect ratio.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        for (int index = 0; index < inputs.length; index++) ...<Widget>[
          if (index > 0) const Divider(height: 1),
          ListTile(
            contentPadding: const EdgeInsets.only(left: AppSpacing.xs),
            title: Text(inputs[index].name),
            subtitle: inputs[index].value.isEmpty
                ? null
                : Text(inputs[index].value),
            onTap: () => onEdit(index),
            trailing: IconButton(
              onPressed: () => onRemove(index),
              icon: const Icon(Icons.remove_circle_outline_rounded),
              tooltip: 'Remove input',
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Add Input'),
          ),
        ),
      ],
    );
  }
}
