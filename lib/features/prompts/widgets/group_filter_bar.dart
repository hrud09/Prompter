import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/utils/haptics.dart';

/// Horizontal filter row: All, Favorites, each group, and "New group".
/// Long-press a group to manage it.
class GroupFilterBar extends StatelessWidget {
  const GroupFilterBar({
    super.key,
    required this.groups,
    required this.selectedGroupId,
    required this.favoritesOnly,
    required this.onSelectGroup,
    required this.onFavoritesChanged,
    required this.onCreate,
    required this.onManage,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.gutter),
  });

  final List<PromptGroup> groups;
  final String? selectedGroupId;
  final bool favoritesOnly;
  final ValueChanged<String?> onSelectGroup;
  final ValueChanged<bool> onFavoritesChanged;
  final VoidCallback onCreate;
  final ValueChanged<PromptGroup> onManage;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool allSelected = selectedGroupId == null && !favoritesOnly;
    return SizedBox(
      height: AppSpacing.minTouch,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        children: <Widget>[
          _Chip(
            label: 'All',
            selected: allSelected,
            onTap: () {
              onFavoritesChanged(false);
              onSelectGroup(null);
            },
          ),
          _Chip(
            label: 'Favorites',
            selected: favoritesOnly,
            leading: Icon(
              favoritesOnly ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 16,
              color: palette.favorite,
            ),
            onTap: () => onFavoritesChanged(!favoritesOnly),
          ),
          for (final PromptGroup group in groups)
            _Chip(
              label: group.name,
              selected: selectedGroupId == group.id,
              leading: Container(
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
              onTap: () =>
                  onSelectGroup(selectedGroupId == group.id ? null : group.id),
              onLongPress: () => onManage(group),
              semanticHint: 'Long-press to rename, recolor or delete',
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ActionChip(
              avatar: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New group'),
              onPressed: onCreate,
              side: BorderSide(
                color: Theme.of(context).colorScheme.outline,
                style: BorderStyle.solid,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    this.onLongPress,
    this.semanticHint,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget? leading;
  final String? semanticHint;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm, top: 6, bottom: 6),
      child: Semantics(
        hint: semanticHint,
        child: GestureDetector(
          onLongPress: onLongPress == null
              ? null
              : () {
                  Haptics.selection();
                  onLongPress!();
                },
          child: FilterChip(
            label: Text(label),
            avatar: leading,
            selected: selected,
            onSelected: (_) {
              Haptics.selection();
              onTap();
            },
            labelStyle: TextStyle(
              color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
            side: BorderSide(
              color: selected ? Colors.transparent : scheme.outlineVariant,
            ),
          ),
        ),
      ),
    );
  }
}
