import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../data/repositories/prompt_group_repository.dart';
import '../../../data/repositories/prompt_repository.dart';
import '../../../data/repositories/prompt_version_repository.dart';
import '../../../models/custom_input.dart';
import '../../../models/prompt.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/services/image_picker_service.dart';
import '../../../shared/services/image_storage_service.dart';
import '../../../shared/utils/haptics.dart';
import '../../../shared/utils/prompt_variables.dart';
import '../../../shared/widgets/adaptive_body.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../prompts/controllers/groups_controller.dart';
import '../../prompts/controllers/prompts_controller.dart';
import '../controllers/editor_draft_store.dart';
import '../controllers/prompt_editor_controller.dart';
import '../widgets/custom_input_sheet.dart';
import '../widgets/custom_inputs_section.dart';
import '../widgets/group_picker_section.dart';
import '../widgets/image_source_sheet.dart';
import '../widgets/prompt_images_section.dart';
import '../widgets/version_tab_bar.dart';

enum _SaveState { idle, saving, success }

class PromptEditorScreen extends StatefulWidget {
  const PromptEditorScreen({super.key, this.prompt});

  final Prompt? prompt;

  @override
  State<PromptEditorScreen> createState() => _PromptEditorScreenState();
}

class _PromptEditorScreenState extends State<PromptEditorScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey _titleKey = GlobalKey();
  final GlobalKey _promptKey = GlobalKey();
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _promptFocus = FocusNode();
  late final PromptEditorController _controller;
  late final AnimationController _successController;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  _SaveState _saveState = _SaveState.idle;
  EditorDraft? _restorableDraft;
  Timer? _draftTimer;
  int _shakeCount = 0;

  bool get _isNew => widget.prompt == null;

  @override
  void initState() {
    super.initState();
    _controller = PromptEditorController(
      promptsController: context.read<PromptsController>(),
      versionRepository: context.read<PromptVersionRepository>(),
      groupRepository: context.read<PromptGroupRepository>(),
      imageStorage: context.read<ImageStorageService>(),
      imagePicker: context.read<ImagePickerService>(),
      existing: widget.prompt,
    );
    _successController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 520),
        )..addStatusListener((AnimationStatus status) {
          if (status == AnimationStatus.completed && mounted) {
            Navigator.of(context).pop(true);
          }
        });
    if (_isNew) {
      _loadDraft();
      _controller.titleController.addListener(_scheduleDraftSave);
      _controller.descriptionController.addListener(_scheduleDraftSave);
      _controller.activeVersion.promptTextController.addListener(
        _scheduleDraftSave,
      );
    }
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _successController.dispose();
    _titleFocus.dispose();
    _promptFocus.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    final EditorDraft? draft = await EditorDraftStore.load();
    if (draft != null && mounted && !_controller.hasUnsavedChanges) {
      setState(() => _restorableDraft = draft);
    }
  }

  void _scheduleDraftSave() {
    if (_saveState != _SaveState.idle) {
      return;
    }
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 700), () {
      EditorDraftStore.save(_controller.currentDraft);
    });
  }

  void _restoreDraft() {
    final EditorDraft? draft = _restorableDraft;
    if (draft == null) {
      return;
    }
    _controller.applyDraft(draft);
    Haptics.success();
    setState(() => _restorableDraft = null);
  }

  void _dismissDraft() {
    EditorDraftStore.clear();
    setState(() => _restorableDraft = null);
  }

  Future<void> _handleSave() async {
    if (_saveState != _SaveState.idle || _controller.isLoading) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() {
        _autovalidateMode = AutovalidateMode.onUserInteraction;
        _shakeCount++;
      });
      _revealFirstError();
      showAppSnackBar(
        context,
        'Add a title and a prompt before saving.',
        isError: true,
      );
      return;
    }
    setState(() => _saveState = _SaveState.saving);
    try {
      final Prompt? saved = await _controller.save();
      if (!mounted) {
        return;
      }
      if (saved == null) {
        setState(() => _saveState = _SaveState.idle);
        return;
      }
      _draftTimer?.cancel();
      if (_isNew) {
        unawaited(EditorDraftStore.clear());
      }
      Haptics.success();
      setState(() => _saveState = _SaveState.success);
      final bool reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      _successController.duration = reduce
          ? Duration.zero
          : const Duration(milliseconds: 520);
      unawaited(_successController.forward());
    } on PromptRepositoryException catch (error) {
      if (mounted) {
        setState(() => _saveState = _SaveState.idle);
        showAppSnackBar(context, error.message, isError: true);
      }
    }
  }

  /// Scrolls to and focuses the first field that failed validation.
  void _revealFirstError() {
    final bool titleMissing = _controller.titleController.text.trim().isEmpty;
    final GlobalKey key = titleMissing ? _titleKey : _promptKey;
    final FocusNode focus = titleMissing ? _titleFocus : _promptFocus;
    final BuildContext? fieldContext = key.currentContext;
    if (fieldContext != null) {
      Scrollable.ensureVisible(
        fieldContext,
        alignment: 0.2,
        duration: AppMotion.of(context, AppMotion.slow),
        curve: AppMotion.emphasized,
      );
    }
    focus.requestFocus();
  }

  Future<void> _handlePop(bool didPop, Object? result) async {
    if (didPop) {
      return;
    }
    if (_saveState != _SaveState.idle) {
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (!_controller.hasUnsavedChanges) {
      Navigator.of(context).pop(false);
      return;
    }
    final bool discard = await showConfirmationDialog(
      context,
      title: 'Discard changes?',
      message: 'Your edits to this prompt will not be saved.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      isDestructive: true,
    );
    if (discard && mounted) {
      _draftTimer?.cancel();
      if (_isNew) {
        unawaited(EditorDraftStore.clear());
      }
      Navigator.of(context).pop(false);
    }
  }

  Future<void> _addImages(PromptImageTarget target) async {
    final bool isReference = target == PromptImageTarget.reference;
    final PromptImageSource? source = await showImageSourceSheet(
      context,
      title: isReference ? 'Add reference image' : 'Add example output',
      allowCamera: _controller.supportsCamera,
    );
    if (source == null || !mounted) {
      return;
    }
    try {
      await _controller.addImages(target, source);
    } on ImagePickerFailure catch (error) {
      if (mounted) {
        showAppSnackBar(context, error.message, isError: true);
      }
    } on ImageStorageException catch (error) {
      if (mounted) {
        showAppSnackBar(context, error.message, isError: true);
      }
    }
  }

  void _removeImage(PromptImageTarget target, int index) {
    final String? removed = _controller.removeImage(target, index);
    if (removed == null) {
      return;
    }
    Haptics.destructive();
    showAppSnackBar(
      context,
      'Image removed',
      icon: Icons.hide_image_outlined,
      actionLabel: 'Undo',
      onAction: () => _controller.restoreImage(target, index, removed),
    );
  }

  Future<void> _addCustomInput() async {
    final CustomInput? input = await showCustomInputSheet(context);
    if (input != null) {
      _controller.addCustomInput(input);
    }
  }

  Future<void> _editCustomInput(int index) async {
    final List<CustomInput> inputs = _controller.customInputs;
    if (index >= inputs.length) {
      return;
    }
    final CustomInput? updated = await showCustomInputSheet(
      context,
      initial: inputs[index],
    );
    if (updated != null) {
      _controller.updateCustomInput(index, updated);
    }
  }

  void _removeCustomInput(int index) {
    final List<CustomInput> inputs = _controller.customInputs;
    if (index >= inputs.length) {
      return;
    }
    final CustomInput removed = inputs[index];
    _controller.removeCustomInput(index);
    showAppSnackBar(
      context,
      'Input removed',
      icon: Icons.remove_circle_outline_rounded,
      actionLabel: 'Undo',
      onAction: () => _controller.insertCustomInput(index, removed),
    );
  }

  Future<void> _handleVersionMenuAction(
    int index,
    VersionTabMenuAction action,
  ) async {
    switch (action) {
      case VersionTabMenuAction.rename:
        final String? label = await _promptForVersionLabel(
          initial: _controller.versions[index].label,
        );
        if (label != null && label.isNotEmpty) {
          _controller.renameVersion(index, label);
        }
      case VersionTabMenuAction.duplicate:
        _controller.selectVersion(index);
        _controller.addVersion(duplicateActive: true);
      case VersionTabMenuAction.delete:
        final bool confirmed = await showConfirmationDialog(
          context,
          title: 'Delete version?',
          highlight: _controller.versions[index].label,
          message: 'This version and its images will be removed when you save.',
          confirmLabel: 'Delete',
          isDestructive: true,
        );
        if (confirmed) {
          _controller.removeVersion(index);
        }
    }
  }

  Future<String?> _promptForVersionLabel({required String initial}) async {
    final TextEditingController controller = TextEditingController(
      text: initial,
    );
    try {
      return await showDialog<String>(
        context: context,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            title: const Text('Rename version'),
            content: TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              onSubmitted: (String value) =>
                  Navigator.of(dialogContext).pop(value.trim()),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(controller.text.trim()),
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): _handleSave,
        const SingleActivator(LogicalKeyboardKey.keyS, control: true):
            _handleSave,
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: _handlePop,
        child: Scaffold(
          appBar: AppBar(
            title: Text(_isNew ? 'New Prompt' : 'Edit Prompt'),
            actions: <Widget>[
              ListenableBuilder(
                listenable: _controller,
                builder: (BuildContext context, Widget? child) => _SaveButton(
                  state: _saveState,
                  enabled: !_controller.isLoading,
                  onPressed: _handleSave,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
          ),
          body: ListenableBuilder(
            listenable: _controller,
            builder: (BuildContext context, Widget? child) {
              if (_controller.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              return AdaptiveBody(
                maxWidth: 760,
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autovalidateMode,
                  child: _EditorForm(
                    controller: _controller,
                    titleKey: _titleKey,
                    promptKey: _promptKey,
                    titleFocus: _titleFocus,
                    promptFocus: _promptFocus,
                    shakeCount: _shakeCount,
                    draftBanner: _restorableDraft == null
                        ? null
                        : _DraftBanner(
                            onRestore: _restoreDraft,
                            onDismiss: _dismissDraft,
                          ),
                    onAddImages: _addImages,
                    onRemoveImage: _removeImage,
                    onAddCustomInput: _addCustomInput,
                    onEditCustomInput: _editCustomInput,
                    onRemoveCustomInput: _removeCustomInput,
                    onVersionMenuAction: _handleVersionMenuAction,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Save → spinner → check.
class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.state,
    required this.enabled,
    required this.onPressed,
  });

  final _SaveState state;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Widget child = switch (state) {
      _SaveState.idle => const Text('Save', key: ValueKey<String>('idle')),
      _SaveState.saving => const SizedBox.square(
        key: ValueKey<String>('saving'),
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
      ),
      _SaveState.success => const Icon(
        Icons.check_rounded,
        key: ValueKey<String>('success'),
        size: 22,
      ),
    };
    return Semantics(
      button: true,
      label: state == _SaveState.success ? 'Saved' : 'Save',
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.base),
        child: FilledButton(
          onPressed: enabled && state == _SaveState.idle ? onPressed : () {},
          style: FilledButton.styleFrom(
            minimumSize: const Size(76, 40),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            backgroundColor: state == _SaveState.success
                ? palette.success
                : null,
          ),
          child: AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.base),
            transitionBuilder: (Widget c, Animation<double> a) =>
                ScaleTransition(
                  scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
                  child: FadeTransition(opacity: a, child: c),
                ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _DraftBanner extends StatelessWidget {
  const _DraftBanner({required this.onRestore, required this.onDismiss});

  final VoidCallback onRestore;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        12,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.history_rounded,
                color: theme.colorScheme.onPrimaryContainer,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'You have an unsaved draft from last time.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              TextButton(onPressed: onDismiss, child: const Text('Discard')),
              TextButton(onPressed: onRestore, child: const Text('Restore')),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shakes its child horizontally whenever [trigger] changes.
class _Shake extends StatelessWidget {
  const _Shake({required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (trigger == 0) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(trigger),
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.of(context, const Duration(milliseconds: 420)),
      builder: (BuildContext context, double t, Widget? child) {
        final double offset = (1 - t) * 8 * _wave(t);
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: child,
    );
  }

  static double _wave(double t) {
    final double x = t * 6;
    return (x - x.floorToDouble() < 0.5 ? 1 : -1).toDouble();
  }
}

class _EditorSection extends StatelessWidget {
  const _EditorSection({required this.title, required this.child, this.icon});

  final String title;
  final IconData? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: theme.textTheme.titleMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _EditorForm extends StatelessWidget {
  const _EditorForm({
    required this.controller,
    required this.titleKey,
    required this.promptKey,
    required this.titleFocus,
    required this.promptFocus,
    required this.shakeCount,
    required this.draftBanner,
    required this.onAddImages,
    required this.onRemoveImage,
    required this.onAddCustomInput,
    required this.onEditCustomInput,
    required this.onRemoveCustomInput,
    required this.onVersionMenuAction,
  });

  final PromptEditorController controller;
  final GlobalKey titleKey;
  final GlobalKey promptKey;
  final FocusNode titleFocus;
  final FocusNode promptFocus;
  final int shakeCount;
  final Widget? draftBanner;
  final ValueChanged<PromptImageTarget> onAddImages;
  final void Function(PromptImageTarget target, int index) onRemoveImage;
  final VoidCallback onAddCustomInput;
  final ValueChanged<int> onEditCustomInput;
  final ValueChanged<int> onRemoveCustomInput;
  final void Function(int index, VersionTabMenuAction action)
  onVersionMenuAction;

  String? _required(String? value, String message) =>
      (value ?? '').trim().isEmpty ? message : null;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool titleMissing = controller.titleController.text.trim().isEmpty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        AppSpacing.sm,
        AppSpacing.gutter,
        48,
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: <Widget>[
        AnimatedSize(
          duration: AppMotion.of(context, AppMotion.base),
          curve: AppMotion.standard,
          child: draftBanner ?? const SizedBox(width: double.infinity),
        ),
        _EditorSection(
          title: 'Details',
          icon: Icons.notes_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Shake(
                trigger: titleMissing ? shakeCount : 0,
                child: TextFormField(
                  key: titleKey,
                  focusNode: titleFocus,
                  controller: controller.titleController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.sentences,
                  style: theme.textTheme.titleMedium,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    hintText: 'Prompt title',
                  ),
                  validator: (String? value) =>
                      _required(value, 'Add a title for this prompt.'),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: controller.descriptionController,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'What is this prompt for? (optional)',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Groups', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              Consumer<GroupsController>(
                builder:
                    (
                      BuildContext context,
                      GroupsController groupsController,
                      Widget? child,
                    ) {
                      return GroupPickerSection(
                        groups: groupsController.groups,
                        selectedGroupIds: controller.selectedGroupIds,
                        onToggle: controller.toggleGroup,
                        onCreate: (PromptGroup group) =>
                            controller.toggleGroup(group.id),
                      );
                    },
              ),
            ],
          ),
        ),
        _EditorSection(
          title: 'Prompt',
          icon: Icons.auto_awesome_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              VersionTabBar(
                labels: <String>[
                  for (final PromptVersionDraft draft in controller.versions)
                    draft.label,
                ],
                activeIndex: controller.activeVersionIndex,
                onSelect: controller.selectVersion,
                onAdd: () => controller.addVersion(),
                onMenuAction: onVersionMenuAction,
              ),
              const SizedBox(height: 12),
              _Shake(
                trigger: titleMissing ? 0 : shakeCount,
                child: TextFormField(
                  key: promptKey,
                  focusNode: promptFocus,
                  controller: controller.activeVersion.promptTextController,
                  minLines: 8,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppTheme.promptTextStyle(context),
                  decoration: const InputDecoration(
                    hintText: 'Write the full prompt here…\nUse {{name}} for parts you change each time.',
                    alignLabelWithHint: true,
                  ),
                  validator: (String? value) =>
                      _required(value, 'Write the prompt before saving.'),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              _PromptFieldFooter(controller: controller),
            ],
          ),
        ),
        _EditorSection(
          title: 'Images',
          icon: Icons.photo_library_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PromptImagesSection(
                label: 'Reference images',
                helperText: 'Images you use as input or inspiration.',
                images: controller.referenceImages,
                isBusy: controller.isImporting,
                onAdd: () => onAddImages(PromptImageTarget.reference),
                onOpen: (int index) => AppRouter.openImageViewer(
                  context,
                  imageFileNames: controller.referenceImages,
                  initialIndex: index,
                ),
                onRemove: (int index) =>
                    onRemoveImage(PromptImageTarget.reference, index),
                onReorder: (int a, int b) =>
                    controller.reorderImage(PromptImageTarget.reference, a, b),
              ),
              const SizedBox(height: AppSpacing.lg),
              PromptImagesSection(
                label: 'Example outputs',
                helperText: 'Results produced with this version.',
                images: controller.outputImages,
                isBusy: controller.isImporting,
                onAdd: () => onAddImages(PromptImageTarget.output),
                onOpen: (int index) => AppRouter.openImageViewer(
                  context,
                  imageFileNames: controller.outputImages,
                  initialIndex: index,
                ),
                onRemove: (int index) =>
                    onRemoveImage(PromptImageTarget.output, index),
                onReorder: (int a, int b) =>
                    controller.reorderImage(PromptImageTarget.output, a, b),
              ),
            ],
          ),
        ),
        _EditorSection(
          title: 'Other inputs',
          icon: Icons.tune_rounded,
          child: CustomInputsSection(
            inputs: controller.customInputs,
            onAdd: onAddCustomInput,
            onEdit: onEditCustomInput,
            onRemove: onRemoveCustomInput,
          ),
        ),
      ],
    );
  }
}

class _PromptFieldFooter extends StatelessWidget {
  const _PromptFieldFooter({required this.controller});

  final PromptEditorController controller;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller.activeVersion.promptTextController,
      builder: (BuildContext context, TextEditingValue value, Widget? child) {
        final int variables = PromptVariables.find(value.text).length;
        return Row(
          children: <Widget>[
            TextButton.icon(
              onPressed: () {
                Haptics.selection();
                controller.insertVariable();
              },
              icon: const Icon(Icons.data_object_rounded, size: 18),
              label: const Text('Insert variable'),
            ),
            const Spacer(),
            Text(
              '${variables > 0 ? '$variables var · ' : ''}${value.text.length} chars',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppPalette.of(context).textMuted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        );
      },
    );
  }
}
