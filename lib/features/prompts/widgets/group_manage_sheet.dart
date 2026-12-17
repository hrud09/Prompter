import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/utils/haptics.dart';
import '../../../shared/widgets/app_sheet.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../controllers/groups_controller.dart';
import '../controllers/prompts_controller.dart';

/// Rename, recolor or delete a group.
Future<void> showGroupManageSheet(BuildContext context, PromptGroup group) {
  return showAppSheet<void>(
    context,
    builder: (BuildContext sheetContext) => _GroupManageSheet(group: group),
  );
}

class _GroupManageSheet extends StatefulWidget {
  const _GroupManageSheet({required this.group});

  final PromptGroup group;

  @override
  State<_GroupManageSheet> createState() => _GroupManageSheetState();
}

class _GroupManageSheetState extends State<_GroupManageSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.group.name,
  );
  late int _colorIndex = AppColors.groupHues.indexOf(
    AppPalette.groupColor(widget.group.id, colorIndex: widget.group.colorIndex),
  );
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String name = _name.text.trim();
    if (name.isEmpty || _busy) {
      return;
    }
    setState(() => _busy = true);
    final GroupsController groups = context.read<GroupsController>();
    final PromptsController prompts = context.read<PromptsController>();
    try {
      if (name != widget.group.name) {
        await groups.rename(widget.group, name);
      }
      if (_colorIndex != widget.group.colorIndex) {
        final PromptGroup latest = groups.groups.firstWhere(
          (PromptGroup g) => g.id == widget.group.id,
          orElse: () => widget.group,
        );
        await groups.setColor(latest, _colorIndex);
      }
      await prompts.load();
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on Object {
      if (mounted) {
        setState(() => _busy = false);
        showAppSnackBar(context, 'Could not update this group.', isError: true);
      }
    }
  }

  Future<void> _delete() async {
    final bool confirmed = await showConfirmationDialog(
      context,
      title: 'Delete group?',
      highlight: widget.group.name,
      message: 'Prompts in this group are kept. Only the group is removed.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final GroupsController groups = context.read<GroupsController>();
    final PromptsController prompts = context.read<PromptsController>();
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await groups.delete(widget.group);
      if (prompts.groupFilter == widget.group.id) {
        prompts.filterByGroup(null);
      } else {
        await prompts.load();
      }
      Haptics.destructive();
      navigator.pop();
      messenger.hideCurrentSnackBar();
      if (mounted) {
        showAppSnackBar(context, 'Group deleted');
      }
    } on Object {
      if (mounted) {
        showAppSnackBar(context, 'Could not delete this group.', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Edit group', style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Name'),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Color', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (int i = 0; i < AppColors.groupHues.length; i++)
              _Swatch(
                color: AppColors.groupHues[i],
                selected: i == _colorIndex,
                onTap: () {
                  Haptics.selection();
                  setState(() => _colorIndex = i);
                },
                index: i,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save changes'),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton.icon(
          onPressed: _busy ? null : _delete,
          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Delete group'),
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
    required this.index,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Color ${index + 1}',
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: AnimatedContainer(
          duration: AppMotion.of(context, AppMotion.base),
          curve: AppMotion.standard,
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent,
              width: 3,
            ),
          ),
          child: selected
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
              : null,
        ),
      ),
    );
  }
}
