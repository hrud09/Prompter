import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/custom_input.dart';
import '../../../shared/widgets/app_sheet.dart';

Future<CustomInput?> showCustomInputSheet(
  BuildContext context, {
  CustomInput? initial,
}) {
  return showAppSheet<CustomInput>(
    context,
    title: initial == null ? 'Add input' : 'Edit input',
    builder: (BuildContext sheetContext) => _CustomInputForm(initial: initial),
  );
}

class _CustomInputForm extends StatefulWidget {
  const _CustomInputForm({this.initial});

  final CustomInput? initial;

  @override
  State<_CustomInputForm> createState() => _CustomInputFormState();
}

class _CustomInputFormState extends State<_CustomInputForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.initial?.name ?? '',
  );
  late final TextEditingController _value = TextEditingController(
    text: widget.initial?.value ?? '',
  );

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context)
        .pop(CustomInput(name: _name.text.trim(), value: _value.text.trim()));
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
            autofocus: widget.initial == null,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'e.g. Model',
            ),
            validator: (String? value) =>
                (value ?? '').trim().isEmpty ? 'Give this input a name.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _value,
            textInputAction: TextInputAction.done,
            minLines: 1,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Value',
              hintText: 'e.g. Midjourney',
            ),
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _submit,
            child: Text(widget.initial == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }
}
