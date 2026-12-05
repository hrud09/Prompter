import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/prompt.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/utils/date_formatter.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/bouncing_wrapper.dart';
import '../../../shared/widgets/local_image_view.dart';

enum PromptCardAction { edit, delete }

class PromptCard extends StatelessWidget {
  const PromptCard({
    super.key,
    required this.prompt,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
    this.onCopy,
  });

  static const double _previewHeight = 136;

  final Prompt prompt;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final List<String> referenceImages =
        prompt.previewVersion?.referenceImages ?? const <String>[];
    final List<String> outputImages = prompt.previewVersion?.outputImages ?? const <String>[];
    final String promptText = (prompt.previewVersion?.promptText ?? '').trim();

    return BouncingWrapper(
      onTap: onOpen,
      onLongPress: onEdit,
      lowerBound: 0.97,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: isDark ? 0.55 : 0.75),
            width: 1,
          ),
          boxShadow: AppColors.cardShadow(isDark: isDark),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      prompt.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.25,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _HeaderActionButton(
                    tooltip: 'Copy prompt',
                    icon: Icons.copy_rounded,
                    onPressed: () => _handleCopy(context),
                  ),
                  const SizedBox(width: 6),
                  PopupMenuButton<PromptCardAction>(
                    tooltip: 'Prompt options',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.field),
                    ),
                    onSelected: (PromptCardAction action) {
                      switch (action) {
                        case PromptCardAction.edit:
                          onEdit();
                        case PromptCardAction.delete:
                          onDelete();
                      }
                    },
                    itemBuilder: (BuildContext context) =>
                        <PopupMenuEntry<PromptCardAction>>[
                      const PopupMenuItem<PromptCardAction>(
                        value: PromptCardAction.edit,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit'),
                        ),
                      ),
                      PopupMenuItem<PromptCardAction>(
                        value: PromptCardAction.delete,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.coralRed,
                          ),
                          title: const Text(
                            'Delete',
                            style: TextStyle(
                              color: AppColors.coralRed,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.more_horiz_rounded,
                        color: theme.colorScheme.onSurfaceVariant,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
              if (promptText.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  promptText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 13,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (referenceImages.isNotEmpty || outputImages.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _ImagePreviewGroup(
                        label: 'Reference',
                        images: referenceImages,
                        height: _previewHeight,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ImagePreviewGroup(
                        label: 'Output',
                        images: outputImages,
                        height: _previewHeight,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        for (final PromptGroup group in prompt.groups.take(2))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.royalIndigo.withValues(alpha: isDark ? 0.22 : 0.09),
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                              border: Border.all(
                                color: AppColors.royalIndigo.withValues(alpha: isDark ? 0.35 : 0.15),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              group.name,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: isDark ? AppColors.royalIndigoLight : AppColors.royalIndigo,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        if (prompt.versionCount > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Text(
                              'v${prompt.versionCount}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    DateFormatter.compact(prompt.updatedAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleCopy(BuildContext context) async {
    if (onCopy != null) {
      onCopy!();
      return;
    }
    await HapticFeedback.lightImpact();
    await Clipboard.setData(ClipboardData(text: prompt.previewVersion?.promptText ?? ''));
    if (context.mounted) {
      showAppSnackBar(context, 'Prompt copied');
    }
  }

}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(
              icon,
              color: theme.colorScheme.onSurfaceVariant,
              size: 16,
            ),
          ),
        ),
      ),
    );
  }
}

class _ImagePreviewGroup extends StatelessWidget {
  const _ImagePreviewGroup({
    required this.label,
    required this.images,
    required this.height,
  });

  final String label;
  final List<String> images;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: isDark ? 0.5 : 0.7),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (images.isEmpty)
            Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                size: 22,
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              ),
            )
          else
            LocalImageView(
              fileName: images.first,
              width: double.infinity,
              height: height,
              decodeWidth: 400,
            ),
          Positioned(
            left: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.58),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                label.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 9.5,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          if (images.length > 1)
            Positioned(
              right: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '+${images.length - 1}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
