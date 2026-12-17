import 'package:flutter/material.dart';

import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../models/prompt.dart';
import '../controllers/prompts_controller.dart';
import '../prompt_actions.dart';
import 'prompt_card.dart';

/// Renders prompts as a swipeable list or a responsive grid.
class PromptCollectionSliver extends StatelessWidget {
  const PromptCollectionSliver({
    super.key,
    required this.prompts,
    required this.viewMode,
    this.enableSwipe = true,
  });

  final List<Prompt> prompts;
  final LibraryViewMode viewMode;
  final bool enableSwipe;

  int? _indexOf(Key key) {
    if (key is! ValueKey<String>) {
      return null;
    }
    final int index = prompts.indexWhere((Prompt p) => p.id == key.value);
    return index < 0 ? null : index;
  }

  @override
  Widget build(BuildContext context) {
    if (viewMode == LibraryViewMode.grid) {
      final double textScale = MediaQuery.textScalerOf(context).scale(1);
      return SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 150 + 82 * textScale.clamp(1, 1.6),
        ),
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int index) {
            final Prompt prompt = prompts[index];
            return EntranceAnimation(
              key: ValueKey<String>(prompt.id),
              index: index,
              child: PromptGridCard(
                prompt: prompt,
                onOpen: () => AppRouter.openPromptDetails(context, prompt),
                onMenu: () => PromptActions.showMenu(context, prompt),
                onCopy: () => PromptActions.copy(context, prompt.previewText),
              ),
            );
          },
          childCount: prompts.length,
          findChildIndexCallback: _indexOf,
        ),
      );
    }
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) {
          final Prompt prompt = prompts[index];
          final Widget card = PromptCard(
            prompt: prompt,
            onOpen: () => AppRouter.openPromptDetails(context, prompt),
            onMenu: () => PromptActions.showMenu(context, prompt),
            onCopy: () => PromptActions.copy(context, prompt.previewText),
          );
          return EntranceAnimation(
            key: ValueKey<String>(prompt.id),
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: enableSwipe
                  ? _SwipeActions(prompt: prompt, child: card)
                  : card,
            ),
          );
        },
        childCount: prompts.length,
        findChildIndexCallback: _indexOf,
      ),
    );
  }
}

/// Swipe right to favorite, swipe left to delete (with undo).
class _SwipeActions extends StatelessWidget {
  const _SwipeActions({required this.prompt, required this.child});

  final Prompt prompt;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppPalette palette = AppPalette.of(context);
    return Dismissible(
      key: ValueKey<String>('swipe-${prompt.id}'),
      dismissThresholds: const <DismissDirection, double>{
        DismissDirection.startToEnd: 0.3,
        DismissDirection.endToStart: 0.4,
      },
      background: _SwipeBackground(
        color: palette.favorite,
        foreground: Theme.of(context).colorScheme.onTertiary,
        icon: prompt.isFavorite
            ? Icons.star_outline_rounded
            : Icons.star_rounded,
        label: prompt.isFavorite ? 'Unfavorite' : 'Favorite',
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: _SwipeBackground(
        color: scheme.error,
        foreground: scheme.onError,
        icon: Icons.delete_outline_rounded,
        label: 'Delete',
        alignment: Alignment.centerRight,
      ),
      confirmDismiss: (DismissDirection direction) async {
        if (direction == DismissDirection.startToEnd) {
          await PromptActions.toggleFavorite(context, prompt);
          return false;
        }
        return true;
      },
      onDismissed: (_) => PromptActions.deleteWithUndo(context, prompt),
      child: child,
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.foreground,
    required this.icon,
    required this.label,
    required this.alignment,
  });

  final Color color;
  final Color foreground;
  final IconData icon;
  final String label;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      alignment: alignment,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: foreground),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
