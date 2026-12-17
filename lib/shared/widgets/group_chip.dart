import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../models/prompt_group.dart';

/// A small tag showing a group's color dot and name.
class GroupTag extends StatelessWidget {
  const GroupTag({
    super.key,
    required this.group,
    this.onTap,
    this.dense = true,
  });

  final PromptGroup group;
  final VoidCallback? onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = AppPalette.groupColor(
      group.id,
      colorIndex: group.colorIndex,
    );
    final Widget content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 12,
        vertical: dense ? 3 : 7,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              group.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (dense
                          ? theme.textTheme.labelSmall
                          : theme.textTheme.labelMedium)
                      ?.copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
    return Material(
      color: color.withValues(
        alpha: theme.brightness == Brightness.dark ? 0.18 : 0.09,
      ),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: content,
            ),
    );
  }
}

/// A neutral metadata tag (e.g. version count).
class MetaTag extends StatelessWidget {
  const MetaTag({super.key, required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
