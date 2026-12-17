import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/utils/haptics.dart';
import '../../../shared/widgets/image_thumbnail.dart';
import '../../../shared/widgets/pressable.dart';

/// A labelled row of images that can be added, opened, removed and
/// long-press-dragged to reorder.
class PromptImagesSection extends StatelessWidget {
  const PromptImagesSection({
    super.key,
    required this.label,
    required this.helperText,
    required this.images,
    required this.isBusy,
    required this.onAdd,
    required this.onOpen,
    required this.onRemove,
    required this.onReorder,
  });

  static const double _tileSize = 96;

  final String label;
  final String helperText;
  final List<String> images;
  final bool isBusy;
  final VoidCallback onAdd;
  final ValueChanged<int> onOpen;
  final ValueChanged<int> onRemove;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(label, style: theme.textTheme.titleSmall),
            const Spacer(),
            if (images.length > 1)
              Text(
                'Hold to reorder',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppPalette.of(context).textMuted,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(helperText, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        SizedBox(
          height: _tileSize + 12,
          child: ReorderableListView.builder(
            scrollDirection: Axis.horizontal,
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.only(top: 12),
            clipBehavior: Clip.none,
            itemCount: images.length,
            onReorderStart: (_) => Haptics.selection(),
            onReorderItem: onReorder,
            proxyDecorator:
                (Widget child, int index, Animation<double> animation) =>
                    ScaleTransition(
                      scale: Tween<double>(
                        begin: 1,
                        end: 1.06,
                      ).animate(animation),
                      child: Material(color: Colors.transparent, child: child),
                    ),
            footer: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: _AddImageTile(
                size: _tileSize,
                isBusy: isBusy,
                onTap: onAdd,
              ),
            ),
            itemBuilder: (BuildContext context, int index) {
              return ReorderableDelayedDragStartListener(
                key: ValueKey<String>(images[index]),
                index: index,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ImageThumbnail(
                    fileName: images[index],
                    size: _tileSize,
                    semanticLabel: '$label image ${index + 1}',
                    onTap: () => onOpen(index),
                    onRemove: () => onRemove(index),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AddImageTile extends StatelessWidget {
  const _AddImageTile({
    required this.size,
    required this.isBusy,
    required this.onTap,
  });

  final double size;
  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: Pressable(
        onTap: isBusy ? null : onTap,
        semanticLabel: 'Add image',
        borderRadius: BorderRadius.circular(AppRadius.thumbnail),
        color: scheme.primaryContainer.withValues(alpha: 0.5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.thumbnail),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
          ),
          child: Center(
            child: isBusy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        color: scheme.primary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Add',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: scheme.primary),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
