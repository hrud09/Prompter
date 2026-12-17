import 'package:flutter/material.dart';

import '../../features/image_viewer/screens/image_viewer_screen.dart';
import '../../features/prompt_editor/screens/prompt_editor_screen.dart';
import '../../features/prompts/screens/group_prompts_screen.dart';
import '../../features/prompts/screens/prompt_details_screen.dart';
import '../../models/prompt.dart';
import '../../models/prompt_group.dart';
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
