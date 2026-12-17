import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Small uppercase header above a section.
class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.text, {
    super.key,
    this.trailing,
    this.optional = false,
  });

  final String text;
  final Widget? trailing;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        bottom: AppSpacing.sm,
        left: AppSpacing.xxs,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Row(
              children: <Widget>[
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text(
                      text.toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.textMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
                if (optional) ...<Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '· Optional',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
