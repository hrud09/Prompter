import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/routes/app_router.dart';
import '../../models/prompt.dart';
import '../../shared/utils/haptics.dart';
import '../../shared/widgets/app_sheet.dart';
import '../../shared/widgets/app_snack_bar.dart';
import 'controllers/prompts_controller.dart';

enum PromptMenuAction { open, copy, edit, favorite, delete }

/// Prompt actions shared by the library, group and details screens so
/// they behave the same everywhere.
class PromptActions {
  const PromptActions._();

  static Future<void> copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    Haptics.success();
    if (context.mounted) {
      showAppSnackBar(
        context,
        'Prompt copied',
        icon: Icons.content_copy_rounded,
      );
    }
  }

  static Future<void> toggleFavorite(
    BuildContext context,
    Prompt prompt,
  ) async {
    Haptics.selection();
    if (!context.mounted) {
      return;
    }
    final PromptsController controller = context.read<PromptsController>();
    try {
      await controller.toggleFavorite(prompt);
    } on Object {
      if (context.mounted) {
        showAppSnackBar(context, 'Could not update favorites.', isError: true);
      }
    }
  }

  /// Hides the prompt and offers Undo; it's deleted for real once the
  /// snackbar's undo window passes.
  static void deleteWithUndo(BuildContext context, Prompt prompt) {
    final PromptsController controller = context.read<PromptsController>();
    controller.deleteWithUndo(prompt);
    Haptics.destructive();
    showAppSnackBar(
      context,
      'Prompt deleted',
      icon: Icons.delete_outline_rounded,
      actionLabel: 'Undo',
      onAction: () => controller.undoDelete(prompt.id),
    );
  }

  static Future<void> edit(BuildContext context, Prompt prompt) async {
    final bool saved = await AppRouter.openPromptEditor(
      context,
      prompt: prompt,
    );
    if (saved && context.mounted) {
      showAppSnackBar(context, 'Prompt updated');
    }
  }

  /// Long-press menu.
  static Future<void> showMenu(BuildContext context, Prompt prompt) async {
    Haptics.selection();
    if (!context.mounted) {
      return;
    }
    final PromptMenuAction? action = await showActionSheet<PromptMenuAction>(
      context,
      title: prompt.title,
      actions: <SheetAction<PromptMenuAction>>[
        const SheetAction<PromptMenuAction>(
          value: PromptMenuAction.copy,
          label: 'Copy prompt',
          icon: Icons.copy_rounded,
        ),
        const SheetAction<PromptMenuAction>(
          value: PromptMenuAction.open,
          label: 'Open',
          icon: Icons.open_in_full_rounded,
        ),
        const SheetAction<PromptMenuAction>(
          value: PromptMenuAction.edit,
          label: 'Edit',
          icon: Icons.edit_outlined,
        ),
        SheetAction<PromptMenuAction>(
          value: PromptMenuAction.favorite,
          label: prompt.isFavorite
              ? 'Remove from favorites'
              : 'Add to favorites',
          icon: prompt.isFavorite
              ? Icons.star_rounded
              : Icons.star_outline_rounded,
        ),
        const SheetAction<PromptMenuAction>(
          value: PromptMenuAction.delete,
          label: 'Delete',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
        ),
      ],
    );
    if (action == null || !context.mounted) {
      return;
    }
    switch (action) {
      case PromptMenuAction.open:
        await AppRouter.openPromptDetails(context, prompt);
      case PromptMenuAction.copy:
        await copy(context, prompt.previewVersion?.promptText ?? '');
      case PromptMenuAction.edit:
        await edit(context, prompt);
      case PromptMenuAction.favorite:
        await toggleFavorite(context, prompt);
      case PromptMenuAction.delete:
        deleteWithUndo(context, prompt);
    }
  }
}
