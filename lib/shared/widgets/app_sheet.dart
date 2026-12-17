import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Shows a modal bottom sheet with the app's standard frame: drag handle,
/// optional title, keyboard-aware padding and safe area.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  String? title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) => AppSheetFrame(
      title: title,
      child: Builder(builder: builder),
    ),
  );
}

class AppSheetFrame extends StatelessWidget {
  const AppSheetFrame({super.key, this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.gutter,
            0,
            AppSpacing.gutter,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (title != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(title!, style: theme.textTheme.titleLarge),
                ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// One row of an action sheet.
class SheetAction<T> {
  const SheetAction({
    required this.value,
    required this.label,
    required this.icon,
    this.isDestructive = false,
  });

  final T value;
  final String label;
  final IconData icon;
  final bool isDestructive;
}

/// A list of actions in a bottom sheet. Returns the chosen value.
Future<T?> showActionSheet<T>(
  BuildContext context, {
  String? title,
  Widget? header,
  required List<SheetAction<T>> actions,
}) {
  return showAppSheet<T>(
    context,
    title: title,
    builder: (BuildContext sheetContext) {
      final ColorScheme scheme = Theme.of(sheetContext).colorScheme;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ?header,
          for (final SheetAction<T> action in actions)
            ListTile(
              leading: Icon(
                action.icon,
                color: action.isDestructive ? scheme.error : null,
              ),
              title: Text(
                action.label,
                style: action.isDestructive
                    ? TextStyle(color: scheme.error)
                    : null,
              ),
              onTap: () => Navigator.of(sheetContext).pop(action.value),
            ),
        ],
      );
    },
  );
}
