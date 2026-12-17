import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'local_image_view.dart';
import 'pressable.dart';

class ImageThumbnail extends StatelessWidget {
  const ImageThumbnail({
    super.key,
    required this.fileName,
    required this.size,
    required this.semanticLabel,
    this.onTap,
    this.onRemove,
    this.heroTag,
  });

  final String fileName;
  final double size;
  final String semanticLabel;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    const BorderRadius radius = BorderRadius.all(
      Radius.circular(AppRadius.thumbnail),
    );
    Widget image = LocalImageView(fileName: fileName, decodeWidth: size);
    if (heroTag != null) {
      image = Hero(tag: heroTag!, child: image);
    }
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: Pressable(
              onTap: onTap,
              semanticLabel: semanticLabel,
              borderRadius: radius,
              pressedScale: 0.95,
              color: scheme.surfaceContainerHigh,
              child: Container(
                foregroundDecoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: image,
              ),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: -10,
              right: -10,
              child: _RemoveButton(onPressed: onRemove!),
            ),
        ],
      ),
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    // 40x40 hit area around a 24px visual.
    return Tooltip(
      message: 'Remove image',
      child: Semantics(
        label: 'Remove image',
        button: true,
        child: InkResponse(
          onTap: onPressed,
          radius: 20,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: scheme.inverseSurface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: scheme.surfaceContainerLowest,
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
