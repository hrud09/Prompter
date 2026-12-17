import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/image_viewer/screens/image_viewer_screen.dart';
import '../../features/prompt_editor/screens/prompt_editor_screen.dart';
import '../../features/prompts/screens/group_prompts_screen.dart';
import '../../features/prompts/screens/import_prompts_screen.dart';
import '../../features/prompts/screens/prompt_details_screen.dart';
import '../../models/prompt.dart';
import '../../models/prompt_group.dart';
import '../../shared/services/import/imported_prompt_draft.dart';
import '../../shared/services/prompt_import_service.dart';
import '../../shared/widgets/app_snack_bar.dart';
import '../theme/app_theme.dart';

class AppRouter {
  const AppRouter._();

  static Future<bool> openPromptEditor(
    BuildContext context, {
    Prompt? prompt,
  }) async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => PromptEditorScreen(prompt: prompt),
      ),
    );
    return saved ?? false;
  }

  static Future<void> createPrompt(BuildContext context) async {
    final bool saved = await openPromptEditor(context);
    if (saved && context.mounted) {
      showAppSnackBar(context, 'Prompt saved');
    }
  }

  static Future<void> openPromptDetails(BuildContext context, Prompt prompt) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => PromptDetailsScreen(prompt: prompt),
      ),
    );
  }

  static Future<void> openGroup(BuildContext context, PromptGroup group) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => GroupPromptsScreen(group: group),
      ),
    );
  }

  static Future<void> importPromptsFromFile(BuildContext context) async {
    final PromptImportService importService =
        context.read<PromptImportService>();
    final SortedImportPlan? plan;
    try {
      plan = await importService.pickAndAnalyzeFile();
    } on PromptImportException catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, error.message, isError: true);
      }
      return;
    } on Object {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Could not read the selected file.',
          isError: true,
        );
      }
      return;
    }

    if (plan == null || !context.mounted) {
      return;
    }

    final PromptImportCommitResult? result = await Navigator.of(context)
        .push<PromptImportCommitResult>(
          MaterialPageRoute<PromptImportCommitResult>(
            builder: (BuildContext context) => ImportPromptsScreen(plan: plan!),
          ),
        );

    if (result != null && result.totalApplied > 0 && context.mounted) {
      final List<String> parts = <String>[];
      if (result.importedCount > 0) {
        parts.add(
          result.importedCount == 1
              ? '1 prompt imported'
              : '${result.importedCount} prompts imported',
        );
      }
      if (result.addedVersionsCount > 0) {
        parts.add(
          result.addedVersionsCount == 1
              ? '1 version added'
              : '${result.addedVersionsCount} versions added',
        );
      }
      showAppSnackBar(
        context,
        parts.join(', '),
        icon: Icons.file_download_done_rounded,
      );
    }
  }

  /// Opens the full-screen viewer over the current page with a fade, so
  /// it can be dragged away to dismiss.
  static Future<void> openImageViewer(
    BuildContext context, {
    required List<String> imageFileNames,
    int initialIndex = 0,
    Object? heroTag,
  }) {
    if (imageFileNames.isEmpty) {
      return Future<void>.value();
    }
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.transparent,
        transitionDuration: AppMotion.of(context, AppMotion.base),
        reverseTransitionDuration: AppMotion.of(context, AppMotion.base),
        pageBuilder:
            (BuildContext context, Animation<double> a, Animation<double> b) =>
                ImageViewerScreen(
                  imageFileNames: imageFileNames,
                  initialIndex: initialIndex,
                  heroTag: heroTag,
                ),
        transitionsBuilder: (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondary,
          Widget child,
        ) => FadeTransition(opacity: animation, child: child),
      ),
    );
  }
}
