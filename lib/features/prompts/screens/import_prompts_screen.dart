import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/services/import/imported_prompt_draft.dart';
import '../../../shared/services/prompt_import_service.dart';
import '../../../shared/utils/haptics.dart';
import '../../../shared/widgets/adaptive_body.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/section_label.dart';
import '../controllers/groups_controller.dart';
import '../controllers/prompts_controller.dart';

enum _GroupTargetMode {
  existing,
  createNew,
  none,
}

class ImportPromptsScreen extends StatefulWidget {
  const ImportPromptsScreen({
    super.key,
    required this.plan,
  });

  final SortedImportPlan plan;

  @override
  State<ImportPromptsScreen> createState() => _ImportPromptsScreenState();
}

class _ImportPromptsScreenState extends State<ImportPromptsScreen> {
  late List<ImportedPromptDraft> _drafts;
  late _GroupTargetMode _groupMode;
  String? _selectedExistingGroupId;
  late final TextEditingController _newGroupNameController;
  DuplicateImportPolicy _duplicatePolicy = DuplicateImportPolicy.skip;
  final Set<String> _expandedIds = <String>{};
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _drafts = List<ImportedPromptDraft>.from(widget.plan.prompts);
    if (widget.plan.matchedGroup != null) {
      _groupMode = _GroupTargetMode.existing;
      _selectedExistingGroupId = widget.plan.matchedGroup!.id;
      _newGroupNameController = TextEditingController(
        text: widget.plan.document.suggestedGroupName,
      );
    } else if (widget.plan.proposedNewGroupName != null &&
        widget.plan.proposedNewGroupName!.isNotEmpty) {
      _groupMode = _GroupTargetMode.createNew;
      _newGroupNameController = TextEditingController(
        text: widget.plan.proposedNewGroupName,
      );
    } else {
      _groupMode = _GroupTargetMode.none;
      _newGroupNameController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _newGroupNameController.dispose();
    super.dispose();
  }

  int get _selectedCount =>
      _drafts.where((ImportedPromptDraft d) => d.selected).length;

  int get _effectiveImportCount {
    return _drafts.where((ImportedPromptDraft d) {
      if (!d.selected) {
        return false;
      }
      if (d.isDuplicate && _duplicatePolicy == DuplicateImportPolicy.skip) {
        return false;
      }
      return true;
    }).length;
  }

  void _toggleAll(bool select) {
    Haptics.selection();
    setState(() {
      _drafts = _drafts
          .map((ImportedPromptDraft d) => d.copyWith(selected: select))
          .toList();
    });
  }

  Future<void> _editDraft(int index) async {
    final ImportedPromptDraft draft = _drafts[index];
    final TextEditingController titleCtrl = TextEditingController(
      text: draft.title,
    );
    final TextEditingController descCtrl = TextEditingController(
      text: draft.description,
    );
    final TextEditingController bodyCtrl = TextEditingController(
      text: draft.primaryPromptText,
    );

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Edit Imported Prompt'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bodyCtrl,
                  decoration: const InputDecoration(labelText: 'Prompt Text'),
                  maxLines: 6,
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (saved == true && mounted) {
      final List<ImportedVersionDraft> updatedVersions = draft.versions.isEmpty
          ? <ImportedVersionDraft>[
              ImportedVersionDraft(label: 'v1', promptText: bodyCtrl.text.trim()),
            ]
          : <ImportedVersionDraft>[
              draft.versions.first.copyWith(promptText: bodyCtrl.text.trim()),
              ...draft.versions.skip(1),
            ];
      setState(() {
        _drafts[index] = draft.copyWith(
          title: titleCtrl.text.trim(),
          description: descCtrl.text.trim(),
          versions: updatedVersions,
        );
      });
    }

    titleCtrl.dispose();
    descCtrl.dispose();
    bodyCtrl.dispose();
  }

  Future<void> _confirmImport() async {
    if (_isImporting || _effectiveImportCount == 0) {
      return;
    }
    setState(() => _isImporting = true);
    try {
      final PromptImportService importService =
          context.read<PromptImportService>();
      final PromptsController promptsController =
          context.read<PromptsController>();
      final GroupsController groupsController =
          context.read<GroupsController>();

      final PromptImportCommitResult result = await importService.commitImport(
        drafts: _drafts,
        duplicatePolicy: _duplicatePolicy,
        targetExistingGroupId: _groupMode == _GroupTargetMode.existing
            ? _selectedExistingGroupId
            : null,
        newGroupName: _groupMode == _GroupTargetMode.createNew
            ? _newGroupNameController.text.trim()
            : null,
        newGroupDescription: widget.plan.proposedNewGroupDescription,
      );

      await Future.wait<void>(<Future<void>>[
        groupsController.load(),
        promptsController.load(),
      ]);

      if (!mounted) {
        return;
      }
      Haptics.success();
      Navigator.of(context).pop<PromptImportCommitResult>(result);
    } on Object {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not import prompts. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final List<PromptGroup> groups = context.watch<GroupsController>().groups;
    final int duplicateCount = widget.plan.duplicateCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Import Prompts'),
        actions: <Widget>[
          if (_drafts.isNotEmpty)
            TextButton(
              onPressed: () => _toggleAll(_selectedCount < _drafts.length),
              child: Text(
                _selectedCount < _drafts.length ? 'Select All' : 'Deselect All',
              ),
            ),
        ],
      ),
      body: AdaptiveBody(
        child: _drafts.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.description_outlined,
                        size: 48,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No prompts found in this file',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.plan.document.warnings.isNotEmpty
                            ? widget.plan.document.warnings.first
                            : 'Try a file with readable text or headings.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  AppSpacing.sm,
                  AppSpacing.gutter,
                  100,
                ),
                children: <Widget>[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.file_present_rounded,
                              color: scheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.plan.document.fileName,
                                style: theme.textTheme.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                widget.plan.document.format.label,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Detected ${_drafts.length} ${_drafts.length == 1 ? 'prompt' : 'prompts'}'
                          '${duplicateCount > 0 ? ' • $duplicateCount already in library' : ''}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        for (final String warning
                            in widget.plan.document.warnings) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            warning,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const SectionLabel('Auto-Sort Into Group'),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            ChoiceChip(
                              label: const Text('Create New Group'),
                              selected: _groupMode == _GroupTargetMode.createNew,
                              onSelected: (_) => setState(
                                () => _groupMode = _GroupTargetMode.createNew,
                              ),
                            ),
                            if (groups.isNotEmpty)
                              ChoiceChip(
                                label: const Text('Existing Group'),
                                selected:
                                    _groupMode == _GroupTargetMode.existing,
                                onSelected: (_) => setState(() {
                                  _groupMode = _GroupTargetMode.existing;
                                  _selectedExistingGroupId ??= groups.first.id;
                                }),
                              ),
                            ChoiceChip(
                              label: const Text('No Group'),
                              selected: _groupMode == _GroupTargetMode.none,
                              onSelected: (_) => setState(
                                () => _groupMode = _GroupTargetMode.none,
                              ),
                            ),
                          ],
                        ),
                        if (_groupMode == _GroupTargetMode.createNew) ...<Widget>[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _newGroupNameController,
                            decoration: const InputDecoration(
                              labelText: 'New Group Name',
                              isDense: true,
                            ),
                          ),
                        ],
                        if (_groupMode == _GroupTargetMode.existing &&
                            groups.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedExistingGroupId ??
                                groups.first.id,
                            decoration: const InputDecoration(
                              labelText: 'Select Group',
                              isDense: true,
                            ),
                            items: groups
                                .map(
                                  (PromptGroup g) => DropdownMenuItem<String>(
                                    value: g.id,
                                    child: Text(g.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (String? value) {
                              setState(() => _selectedExistingGroupId = value);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (duplicateCount > 0) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    const SectionLabel('Duplicate Handling'),
                    AppCard(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: DuplicateImportPolicy.values
                            .map(
                              (DuplicateImportPolicy policy) => ChoiceChip(
                                label: Text(policy.label),
                                selected: _duplicatePolicy == policy,
                                onSelected: (_) =>
                                    setState(() => _duplicatePolicy = policy),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  SectionLabel('Prompts ($_selectedCount of ${_drafts.length} selected)'),
                  for (int i = 0; i < _drafts.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(height: 10),
                    _buildDraftCard(context, i, _drafts[i]),
                  ],
                ],
              ),
      ),
      bottomNavigationBar: _drafts.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  8,
                  AppSpacing.gutter,
                  12,
                ),
                child: FilledButton.icon(
                  onPressed:
                      _isImporting || _effectiveImportCount == 0
                          ? null
                          : _confirmImport,
                  icon: _isImporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.file_download_done_rounded),
                  label: Text(
                    _isImporting
                        ? 'Importing...'
                        : 'Import $_effectiveImportCount ${_effectiveImportCount == 1 ? 'Prompt' : 'Prompts'}',
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildDraftCard(
    BuildContext context,
    int index,
    ImportedPromptDraft draft,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool expanded = _expandedIds.contains(draft.id);

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Checkbox(
                value: draft.selected,
                onChanged: (bool? val) {
                  setState(() {
                    _drafts[index] = draft.copyWith(selected: val ?? false);
                  });
                },
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      draft.title,
                      style: theme.textTheme.titleSmall,
                    ),
                    if (draft.description.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        draft.description,
                        maxLines: expanded ? null : 2,
                        overflow: expanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (draft.isDuplicate) ...<Widget>[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Duplicate of "${draft.duplicateOfPromptTitle}"',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit prompt',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => _editDraft(index),
              ),
              IconButton(
                tooltip: expanded ? 'Collapse' : 'Preview prompt text',
                icon: Icon(
                  expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                ),
                onPressed: () {
                  setState(() {
                    if (expanded) {
                      _expandedIds.remove(draft.id);
                    } else {
                      _expandedIds.add(draft.id);
                    }
                  });
                },
              ),
            ],
          ),
          if (expanded) ...<Widget>[
            const Divider(height: 16),
            Text(
              draft.primaryPromptText,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
