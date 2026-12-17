import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/utils/haptics.dart';
import 'new_group_sheet.dart';

class GroupPickerSection extends StatelessWidget {
  const GroupPickerSection({
    super.key,
    required this.groups,
    required this.selectedGroupIds,
    required this.onToggle,
    required this.onCreate,
  });

  final List<PromptGroup> groups;
  final Set<String> selectedGroupIds;
  final ValueChanged<String> onToggle;
  final ValueChanged<PromptGroup> onCreate;

  Future<void> _createGroup(BuildContext context) async {
    final PromptGroup? created = await showNewGroupSheet(context);
    if (created != null) {
      onCreate(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        for (final PromptGroup group in groups)
          FilterChip(
            label: Text(group.name),
            selected: selectedGroupIds.contains(group.id),
            showCheckmark: true,
            checkmarkColor: scheme.onPrimaryContainer,
            avatar: selectedGroupIds.contains(group.id)
                ? null
                : Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppPalette.groupColor(
                        group.id,
                        colorIndex: group.colorIndex,
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
            onSelected: (_) {
              Haptics.selection();
              onToggle(group.id);
            },
          ),
        ActionChip(
          avatar: const Icon(Icons.add_rounded, size: 18),
          label: const Text('New group'),
          onPressed: () => _createGroup(context),
        ),
      ],
    );
  }
}
