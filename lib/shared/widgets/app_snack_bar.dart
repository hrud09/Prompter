import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../utils/haptics.dart';

/// Shows a floating snackbar. Pass [actionLabel] and [onAction] for an
/// action such as Undo. Returns the controller so callers can react when
/// it closes.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  String? actionLabel,
  VoidCallback? onAction,
  Duration? duration,
  IconData? icon,
}) {
  final ThemeData theme = Theme.of(context);
  final AppPalette palette = AppPalette.of(context);
  if (isError) {
    Haptics.error();
  }
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar();
  return messenger.showSnackBar(
    SnackBar(
      backgroundColor: isError
          ? theme.colorScheme.error
          : palette.snackBackground,
      content: Row(
        children: <Widget>[
          Icon(
            icon ??
                (isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_rounded),
            color: isError ? Colors.white : palette.success,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(child: Text(message)),
        ],
      ),
      action: actionLabel == null
          ? null
          : SnackBarAction(
              label: actionLabel,
              textColor: isError ? Colors.white : AppColors.electricBlueLight,
              onPressed: onAction ?? () {},
            ),
      duration:
          duration ??
          Duration(
            milliseconds: actionLabel != null ? 4500 : (isError ? 3500 : 2000),
          ),
    ),
  );
}
