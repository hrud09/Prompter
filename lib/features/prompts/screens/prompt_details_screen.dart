import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../data/repositories/prompt_repository.dart';
import '../../../data/repositories/prompt_version_repository.dart';
import '../../../models/custom_input.dart';
import '../../../models/prompt.dart';
import '../../../models/prompt_group.dart';
import '../../../models/prompt_version.dart';
import '../../../shared/utils/date_formatter.dart';
import '../../../shared/utils/haptics.dart';
import '../../../shared/utils/prompt_variables.dart';
import '../../../shared/widgets/adaptive_body.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/favorite_button.dart';
import '../../../shared/widgets/group_chip.dart';
import '../../../shared/widgets/image_thumbnail.dart';
import '../../../shared/widgets/local_image_view.dart';
import '../../../shared/widgets/section_label.dart';
import '../controllers/prompts_controller.dart';
import '../prompt_actions.dart';
import '../widgets/prompt_card.dart';
import '../widgets/use_prompt_sheet.dart';

enum _DetailsMenuAction { delete }

class PromptDetailsScreen extends StatefulWidget {
  const PromptDetailsScreen({super.key, required this.prompt});

  final Prompt prompt;

  @override
  State<PromptDetailsScreen> createState() => _PromptDetailsScreenState();
}

class _PromptDetailsScreenState extends State<PromptDetailsScreen> {
  late Prompt _prompt;
  List<PromptVersion> _versions = const <PromptVersion>[];
  int _activeVersionIndex = 0;
  bool _isLoadingVersions = true;
  bool _wrapText = true;

  @override
  void initState() {
    super.initState();
    _prompt = widget.prompt;
    _loadVersions();
  }

  Future<void> _loadVersions() async {
    try {
      final List<PromptVersion> versions = await context
          .read<PromptVersionRepository>()
          .fetchForPrompt(_prompt.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _versions = versions;
        _activeVersionIndex = _activeVersionIndex.clamp(
          0,
          versions.isEmpty ? 0 : versions.length - 1,
        );
        _isLoadingVersions = false;
      });
    } on Object {
      if (mounted) {
        setState(() => _isLoadingVersions = false);
      }
    }
  }

  PromptVersion? get _activeVersion =>
      _versions.isEmpty ? null : _versions[_activeVersionIndex];

  Future<void> _copyPrompt() =>
      PromptActions.copy(context, _activeVersion?.promptText ?? '');

  Future<void> _editPrompt() async {
    final bool saved = await AppRouter.openPromptEditor(
      context,
      prompt: _prompt,
    );
    if (!saved || !mounted) {
      return;
    }
    showAppSnackBar(context, 'Prompt updated');
    await _reloadPrompt();
  }

  Future<void> _reloadPrompt() async {
    final PromptsController controller = context.read<PromptsController>();
    try {
      final Prompt? updated = await controller.findById(_prompt.id);
      if (!mounted) {
        return;
      }
      if (updated == null) {
        Navigator.of(context).pop();
        return;
      }
      setState(() => _prompt = updated);
      await _loadVersions();
    } on PromptRepositoryException catch (error) {
      if (mounted) {
        showAppSnackBar(context, error.message, isError: true);
      }
    }
  }

  Future<void> _toggleFavorite(bool value) async {
    final Prompt before = _prompt;
    setState(() => _prompt = _prompt.copyWith(isFavorite: value));
    if (value) {
      Haptics.success();
    }
    await PromptActions.toggleFavorite(context, before);
  }

  void _deletePrompt() {
    PromptActions.deleteWithUndo(context, _prompt);
    Navigator.of(context).pop();
  }

  void _selectVersion(int index) {
    Haptics.selection();
    setState(() => _activeVersionIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PromptVersion? version = _activeVersion;
    final String? cover = _prompt.coverImage;
    final String promptText = version?.promptText ?? '';
    final bool hasVariables = PromptVariables.find(promptText).isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          FavoriteButton(
            isFavorite: _prompt.isFavorite,
            onChanged: _toggleFavorite,
          ),
          IconButton(
            tooltip: 'Edit',
            onPressed: _editPrompt,
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<_DetailsMenuAction>(
            tooltip: 'Prompt options',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (_DetailsMenuAction action) {
              switch (action) {
                case _DetailsMenuAction.delete:
                  _deletePrompt();
              }
            },
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<_DetailsMenuAction>>[
                  PopupMenuItem<_DetailsMenuAction>(
                    value: _DetailsMenuAction.delete,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: theme.colorScheme.error,
                      ),
                      title: Text(
                        'Delete',
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
                ],
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      bottomNavigationBar: _isLoadingVersions
          ? null
          : _ActionBar(
              onCopy: _copyPrompt,
              onFill: hasVariables
                  ? () => showUsePromptSheet(context, promptText: promptText)
                  : null,
            ),
      body: AdaptiveBody(
        maxWidth: 760,
        child: _isLoadingVersions
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  AppSpacing.xs,
                  AppSpacing.gutter,
                  AppSpacing.xl,
                ),
                children: <Widget>[
                  if (cover != null) ...<Widget>[
                    _CoverImage(
                      fileName: cover,
                      heroTag: promptCoverHeroTag(_prompt.id),
                      onTap: () => _openCover(cover),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Text(_prompt.title, style: theme.textTheme.headlineSmall),
                  if (_prompt.description.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _prompt.description,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      for (final PromptGroup group in _prompt.groups)
                        GroupTag(
                          group: group,
                          dense: false,
                          onTap: () => AppRouter.openGroup(context, group),
                        ),
                      Text(
                        'Updated ${DateFormatter.full(_prompt.updatedAt)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppPalette.of(context).textMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  if (_versions.length > 1) ...<Widget>[
                    const SizedBox(height: AppSpacing.lg),
                    _VersionSelector(
                      labels: <String>[
                        for (final PromptVersion v in _versions) v.label,
                      ],
                      activeIndex: _activeVersionIndex,
                      onSelect: _selectVersion,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.base),
                    switchInCurve: AppMotion.standard,
                    transitionBuilder: (
                      Widget child,
                      Animation<double> animation,
                    ) => FadeTransition(opacity: animation, child: child),
                    child: Column(
                      key: ValueKey<String?>(version?.id),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SectionLabel(
                          'Prompt',
                          trailing: _WrapToggle(
                            wrap: _wrapText,
                            onChanged: (bool v) =>
                                setState(() => _wrapText = v),
                          ),
                        ),
                        _PromptTextBox(text: promptText, wrap: _wrapText),
                        if (version?.referenceImages.isNotEmpty ??
                            false) ...<Widget>[
                          const SizedBox(height: AppSpacing.lg),
                          _ImageStrip(
                            label: 'Reference images',
                            images: version!.referenceImages,
                          ),
                        ],
                        if (version?.outputImages.isNotEmpty ??
                            false) ...<Widget>[
                          const SizedBox(height: AppSpacing.lg),
                          _ImageStrip(
                            label: 'Example outputs',
                            images: version!.outputImages,
                          ),
                        ],
                        if (version?.customInputs.isNotEmpty ??
                            false) ...<Widget>[
                          const SizedBox(height: AppSpacing.lg),
                          const SectionLabel('Other inputs'),
                          _CustomInputsTable(inputs: version!.customInputs),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _openCover(String cover) {
    final List<String> outputs =
        _prompt.previewVersion?.outputImages ?? const <String>[];
    final List<String> images = outputs.contains(cover)
        ? outputs
        : (_prompt.previewVersion?.referenceImages ?? <String>[cover]);
    AppRouter.openImageViewer(
      context,
      imageFileNames: images,
      initialIndex: images.indexOf(cover).clamp(0, images.length - 1),
      heroTag: promptCoverHeroTag(_prompt.id),
    );
  }
}

/// Sticky bottom bar: the primary action is Copy.
class _ActionBar extends StatefulWidget {
  const _ActionBar({required this.onCopy, this.onFill});

  final Future<void> Function() onCopy;
  final VoidCallback? onFill;

  @override
  State<_ActionBar> createState() => _ActionBarState();
}

class _ActionBarState extends State<_ActionBar> {
  bool _copied = false;
  Timer? _timer;

  Future<void> _copy() async {
    await widget.onCopy();
    if (!mounted) {
      return;
    }
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.gutter,
                12,
                AppSpacing.gutter,
                12,
              ),
              child: Row(
                children: <Widget>[
                  if (widget.onFill != null) ...<Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onFill,
                        icon: const Icon(Icons.data_object_rounded, size: 20),
                        label: const Text('Fill variables'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _copy,
                      style: _copied
                          ? FilledButton.styleFrom(
                              backgroundColor: palette.success,
                            )
                          : null,
                      icon: AnimatedSwitcher(
                        duration: AppMotion.of(context, AppMotion.base),
                        transitionBuilder:
                            (Widget child, Animation<double> a) =>
                                ScaleTransition(
                                  scale: CurvedAnimation(
                                    parent: a,
                                    curve: Curves.easeOutBack,
                                  ),
                                  child: child,
                                ),
                        child: Icon(
                          _copied ? Icons.check_rounded : Icons.copy_rounded,
                          key: ValueKey<bool>(_copied),
                          size: 20,
                        ),
                      ),
                      label: Text(_copied ? 'Copied' : 'Copy'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoverImage extends StatelessWidget {
  const _CoverImage({
    required this.fileName,
    required this.heroTag,
    required this.onTap,
  });

  final String fileName;
  final Object heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open cover image',
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Hero(
                tag: heroTag,
                child: LocalImageView(fileName: fileName, decodeWidth: 900),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VersionSelector extends StatelessWidget {
  const _VersionSelector({
    required this.labels,
    required this.activeIndex,
    required this.onSelect,
  });

  final List<String> labels;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.minTouch,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (BuildContext context, int index) => Center(
          child: ChoiceChip(
            label: Text(labels[index]),
            selected: index == activeIndex,
            onSelected: (_) => onSelect(index),
          ),
        ),
      ),
    );
  }
}

class _WrapToggle extends StatelessWidget {
  const _WrapToggle({required this.wrap, required this.onChanged});

  final bool wrap;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: wrap ? 'Turn off line wrap' : 'Wrap lines',
      isSelected: wrap,
      onPressed: () => onChanged(!wrap),
      icon: Icon(
        wrap ? Icons.wrap_text_rounded : Icons.notes_rounded,
        size: 20,
      ),
    );
  }
}

class _PromptTextBox extends StatelessWidget {
  const _PromptTextBox({required this.text, required this.wrap});

  final String text;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette palette = AppPalette.of(context);
    final Widget body = SelectableText(
      text,
      style: AppTheme.promptTextStyle(context),
    );
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: wrap
                ? body
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: body,
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 8,
            ),
            child: Text(
              '${text.length} characters · ~${PromptVariables.estimateTokens(text)} tokens',
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageStrip extends StatelessWidget {
  const _ImageStrip({required this.label, required this.images});

  static const double _tileSize = 120;

  final String label;
  final List<String> images;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionLabel(
          label,
          trailing: Text(
            '${images.length}',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
        SizedBox(
          height: _tileSize,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: images.length,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(width: 12),
            itemBuilder: (BuildContext context, int index) {
              final Object tag = 'details-$label-$index-${images[index]}';
              return ImageThumbnail(
                fileName: images[index],
                size: _tileSize,
                heroTag: tag,
                semanticLabel: '$label image ${index + 1}',
                onTap: () => AppRouter.openImageViewer(
                  context,
                  imageFileNames: images,
                  initialIndex: index,
                  heroTag: tag,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CustomInputsTable extends StatelessWidget {
  const _CustomInputsTable({required this.inputs});

  final List<CustomInput> inputs;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppPalette palette = AppPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.cardBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        children: <Widget>[
          for (int index = 0; index < inputs.length; index++) ...<Widget>[
            if (index > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: Text(
                      inputs[index].name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: 3,
                    child: SelectableText(
                      inputs[index].value,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
