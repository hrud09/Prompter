import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../data/repositories/prompt_group_repository.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/utils/haptics.dart';
import '../../../shared/widgets/app_sheet.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../prompts/controllers/groups_controller.dart';

Future<PromptGroup?> showNewGroupSheet(BuildContext context) {
  return showAppSheet<PromptGroup>(
    context,
    title: 'New group',
    builder: (BuildContext sheetContext) => const _NewGroupForm(),
  );
}

class _NewGroupForm extends StatefulWidget {
  const _NewGroupForm();

  @override
  State<_NewGroupForm> createState() => _NewGroupFormState();
}

class _NewGroupFormState extends State<_NewGroupForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      final PromptGroup group = await context.read<GroupsController>().create(
        _name.text,
      );
      Haptics.success();
      if (mounted) {
        Navigator.of(context).pop(group);
      }
    } on PromptGroupRepositoryException catch (error) {
      if (mounted) {
        showAppSnackBar(context, error.message, isError: true);
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'e.g. Product Shots',
            ),
            validator: (String? value) =>
                (value ?? '').trim().isEmpty ? 'Give this group a name.' : null,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Text('Create group'),
          ),
        ],
      ),
    );
  }
}
