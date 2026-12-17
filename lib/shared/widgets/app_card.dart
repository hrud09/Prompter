import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'pressable.dart';

/// The app's standard surface: white (or raised dark) with a hairline
/// border and a soft shadow in light mode. Tappable when [onTap] is set.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.onLongPress,
    this.semanticLabel,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette palette = AppPalette.of(context);
    const BorderRadius radius = BorderRadius.all(
      Radius.circular(AppRadius.card),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: palette.cardShadow,
      ),
      child: Pressable(
        onTap: onTap,
        onLongPress: onLongPress,
        semanticLabel: semanticLabel,
        borderRadius: radius,
        pressedScale: onTap == null ? 1 : 0.98,
        color: theme.colorScheme.surfaceContainerLowest,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: borderColor ?? palette.cardBorder),
          ),
          child: child,
        ),
      ),
    );
  }
}
