import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/utils/haptics.dart';
import '../../../shared/widgets/app_sheet.dart';

enum VersionTabMenuAction { rename, duplicate, delete }

/// Version chips with add, plus a long-press (or ⋯) menu to rename,
/// duplicate or delete.
class VersionTabBar extends StatelessWidget {
  const VersionTabBar({
    super.key,
    required this.labels,
    required this.activeIndex,
    required this.onSelect,
    required this.onAdd,
    required this.onMenuAction,
  });

  final List<String> labels;
  final int activeIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final void Function(int index, VersionTabMenuAction action) onMenuAction;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.minTouch,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          for (int index = 0; index < labels.length; index++)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Center(
                child: GestureDetector(
                  onLongPress: () => _showMenu(context, index),
                  child: ChoiceChip(
                    label: Text(labels[index]),
                    selected: index == activeIndex,
                    onSelected: (_) {
                      if (index == activeIndex) {
                        _showMenu(context, index);
                      } else {
                        Haptics.selection();
                        onSelect(index);
                      }
                    },
                    tooltip: index == activeIndex
                        ? 'Tap again for version options'
                        : null,
                  ),
                ),
              ),
            ),
          Center(
            child: ActionChip(
              avatar: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Version'),
              tooltip: 'Add version',
              onPressed: () {
                Haptics.selection();
                onAdd();
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMenu(BuildContext context, int index) async {
    Haptics.selection();
    final VersionTabMenuAction? action =
        await showActionSheet<VersionTabMenuAction>(
          context,
          title: labels[index],
          actions: <SheetAction<VersionTabMenuAction>>[
            const SheetAction<VersionTabMenuAction>(
              value: VersionTabMenuAction.rename,
              label: 'Rename version',
              icon: Icons.drive_file_rename_outline_rounded,
            ),
            const SheetAction<VersionTabMenuAction>(
              value: VersionTabMenuAction.duplicate,
              label: 'Duplicate as new version',
              icon: Icons.copy_all_rounded,
            ),
            if (labels.length > 1)
              const SheetAction<VersionTabMenuAction>(
                value: VersionTabMenuAction.delete,
                label: 'Delete version',
                icon: Icons.delete_outline_rounded,
                isDestructive: true,
              ),
          ],
        );
    if (action != null) {
      onMenuAction(index, action);
    }
  }
}
