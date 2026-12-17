import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/utils/prompt_variables.dart';
import '../../../shared/widgets/app_sheet.dart';
import '../prompt_actions.dart';

/// Fill in a prompt's `{{variables}}`, preview the result, and copy it.
Future<void> showUsePromptSheet(
  BuildContext context, {
  required String promptText,
}) {
  return showAppSheet<void>(
    context,
    title: 'Fill variables',
    builder: (BuildContext sheetContext) =>
        _UsePromptSheet(promptText: promptText),
  );
}

class _UsePromptSheet extends StatefulWidget {
  const _UsePromptSheet({required this.promptText});

  final String promptText;

  @override
  State<_UsePromptSheet> createState() => _UsePromptSheetState();
}

class _UsePromptSheetState extends State<_UsePromptSheet> {
  late final List<String> _names = PromptVariables.find(widget.promptText);
  late final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{
        for (final String name in _names)
          name: TextEditingController()..addListener(_refresh),
      };

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final TextEditingController c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String get _result =>
      PromptVariables.fill(widget.promptText, <String, String>{
        for (final MapEntry<String, TextEditingController> e
            in _controllers.entries)
          e.key: e.value.text,
      });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int filled = _controllers.values
        .where((TextEditingController c) => c.text.trim().isNotEmpty)
        .length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < _names.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              controller: _controllers[_names[i]],
              autofocus: i == 0,
              textInputAction: i == _names.length - 1
                  ? TextInputAction.done
                  : TextInputAction.next,
              decoration: InputDecoration(labelText: _names[i]),
            ),
          ),
        Row(
          children: <Widget>[
            Text('Preview', style: theme.textTheme.labelLarge),
            const Spacer(),
            Text(
              '$filled of ${_names.length} filled',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppPalette.of(context).textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          constraints: const BoxConstraints(maxHeight: 220),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: SingleChildScrollView(
            child: AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.fast),
              child: SelectableText(
                _result,
                key: ValueKey<String>(_result),
                style: AppTheme.promptTextStyle(context),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: () async {
            await PromptActions.copy(context, _result);
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Copy result'),
        ),
      ],
    );
  }
}
