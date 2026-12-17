import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/prompt.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/copy_icon_button.dart';
import '../../../shared/widgets/group_chip.dart';
import '../../../shared/widgets/local_image_view.dart';

/// Hero tag for a prompt's cover image, shared by card and details.
Object promptCoverHeroTag(String promptId) => 'prompt-cover-$promptId';

extension PromptCardData on Prompt {
  String get previewText => (previewVersion?.promptText ?? '').trim();

  /// First output image, else first reference image.
  String? get coverImage {
    final List<String> outputs =
        previewVersion?.outputImages ?? const <String>[];
    if (outputs.isNotEmpty) {
      return outputs.first;
    }
    final List<String> refs =
        previewVersion?.referenceImages ?? const <String>[];
    return refs.isEmpty ? null : refs.first;
  }

  int get imageCount =>
      (previewVersion?.outputImages.length ?? 0) +
      (previewVersion?.referenceImages.length ?? 0);
}

/// Library list card.
class PromptCard extends StatelessWidget {
  const PromptCard({
    super.key,
    required this.prompt,
    required this.onOpen,
    required this.onMenu,
    required this.onCopy,
  });

  final Prompt prompt;
  final VoidCallback onOpen;
  final VoidCallback onMenu;
  final Future<void> Function() onCopy;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? cover = prompt.coverImage;
    final String secondary = prompt.description.trim().isNotEmpty
        ? prompt.description.trim()
        : prompt.previewText;

    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onOpen,
      onLongPress: onMenu,
      semanticLabel: prompt.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (cover != null)
            AspectRatio(
              aspectRatio: 2.4,
              child: _Cover(fileName: cover, promptId: prompt.id),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              14,
              AppSpacing.xs,
              0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          prompt.title,
                          style: theme.textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (secondary.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            secondary,
                            style: theme.textTheme.bodySmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                CopyIconButton(onPressed: onCopy),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              10,
              AppSpacing.md,
              14,
            ),
            child: _Footer(prompt: prompt),
          ),
        ],
      ),
    );
  }
}

/// Library grid tile.
class PromptGridCard extends StatelessWidget {
  const PromptGridCard({
    super.key,
    required this.prompt,
    required this.onOpen,
    required this.onMenu,
    required this.onCopy,
  });

  final Prompt prompt;
  final VoidCallback onOpen;
  final VoidCallback onMenu;
  final Future<void> Function() onCopy;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? cover = prompt.coverImage;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onOpen,
      onLongPress: onMenu,
      semanticLabel: prompt.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                if (cover != null)
                  _Cover(fileName: cover, promptId: prompt.id)
                else
                  _LetterCover(prompt: prompt),
                if (prompt.isFavorite)
                  Positioned(
                    left: AppSpacing.sm,
                    top: AppSpacing.sm,
                    child: _FavoriteBadge(),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 0, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        prompt.title,
                        style: theme.textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormatter.relative(prompt.updatedAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppPalette.of(context).textMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                CopyIconButton(onPressed: onCopy),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.prompt});

  final Prompt prompt;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette palette = AppPalette.of(context);
    final List<PromptGroup> groups = prompt.groups;
    final int images = prompt.imageCount;
    return Row(
      children: <Widget>[
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final PromptGroup group in groups.take(2))
                GroupTag(group: group),
              if (groups.length > 2) MetaTag(label: '+${groups.length - 2}'),
              if (prompt.versionCount > 1)
                MetaTag(
                  label: '${prompt.versionCount} versions',
                  icon: Icons.layers_outlined,
                ),
              if (images > 0)
                MetaTag(
                  label: images == 1 ? '1 image' : '$images images',
                  icon: Icons.image_outlined,
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        if (prompt.isFavorite) ...<Widget>[
          Icon(
            Icons.star_rounded,
            size: 16,
            color: palette.favorite,
            semanticLabel: 'Favorite',
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        Text(
          DateFormatter.relative(prompt.updatedAt),
          style: theme.textTheme.labelSmall?.copyWith(
            color: palette.textMuted,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.fileName, required this.promptId});

  final String fileName;
  final String promptId;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: promptCoverHeroTag(promptId),
      child: LocalImageView(fileName: fileName, decodeWidth: 600),
    );
  }
}

/// Placeholder cover for grid tiles without images: the title's initial on
/// a soft tint of the first group's color.
class _LetterCover extends StatelessWidget {
  const _LetterCover({required this.prompt});

  final Prompt prompt;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = prompt.groups.isEmpty
        ? theme.colorScheme.primary
        : AppPalette.groupColor(
            prompt.groups.first.id,
            colorIndex: prompt.groups.first.colorIndex,
          );
    final String letter = prompt.title.trim().isEmpty
        ? '?'
        : prompt.title.trim()[0].toUpperCase();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.06),
          ],
        ),
      ),
      child: Center(
        child: ExcludeSemantics(
          child: Text(
            letter,
            style: theme.textTheme.displaySmall?.copyWith(
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ),
      ),
    );
  }
}

class _FavoriteBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.star_rounded,
        size: 14,
        color: AppPalette.of(context).favorite,
        semanticLabel: 'Favorite',
      ),
    );
  }
}

/// Fades and slides its child in the first time it's built. [index]
/// staggers the first few items of a list.
class EntranceAnimation extends StatefulWidget {
  const EntranceAnimation({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<EntranceAnimation> createState() => _EntranceAnimationState();
}

class _EntranceAnimationState extends State<EntranceAnimation>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _animation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) {
      return;
    }
    final bool reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final int step = widget.index.clamp(0, 8);
    const int base = 280;
    final int delay = step * 40;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: reduce ? 0 : base + delay),
    );
    _animation = CurvedAnimation(
      parent: _controller!,
      curve: Interval(delay / (base + delay), 1, curve: AppMotion.standard),
    );
    _controller!.forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> animation = _animation!;
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(animation),
        child: widget.child,
      ),
    );
  }
}

/// Loading placeholder shaped like a [PromptCard].
class PromptCardSkeleton extends StatelessWidget {
  const PromptCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    Widget box(double? w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: palette.skeletonBase,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          box(180, 16),
          const SizedBox(height: 10),
          box(double.infinity, 12),
          const SizedBox(height: 6),
          box(220, 12),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              box(64, 18),
              const SizedBox(width: 6),
              box(72, 18),
            ],
          ),
        ],
      ),
    );
  }
}
