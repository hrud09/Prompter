import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/prompt.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/widgets/adaptive_body.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../controllers/prompts_controller.dart';
import '../widgets/prompt_collection_sliver.dart';

/// All prompts in one group. Reached by tapping a group tag on a prompt.
class GroupPromptsScreen extends StatefulWidget {
  const GroupPromptsScreen({super.key, required this.group});

  final PromptGroup group;

  @override
  State<GroupPromptsScreen> createState() => _GroupPromptsScreenState();
}

class _GroupPromptsScreenState extends State<GroupPromptsScreen> {
  List<Prompt>? _prompts;
  late final PromptsController _controller = context.read<PromptsController>();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _controller.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final List<Prompt> prompts = await _controller.fetchForGroup(
        widget.group.id,
      );
      if (mounted) {
        // Respect pending deletes from the shared controller.
        final Set<String> visible = _controller.prompts
            .map((Prompt p) => p.id)
            .toSet();
        final bool homeIsUnfiltered = !_controller.isFiltered;
        setState(() {
          _prompts = homeIsUnfiltered
              ? prompts.where((Prompt p) => visible.contains(p.id)).toList()
              : prompts;
        });
      }
    } on Object {
      if (mounted) {
        setState(() => _prompts = const <Prompt>[]);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color color = AppPalette.groupColor(
      widget.group.id,
      colorIndex: widget.group.colorIndex,
    );
    final List<Prompt>? prompts = _prompts;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(widget.group.name, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
      body: AdaptiveBody(
        maxWidth: 1080,
        child: prompts == null
            ? const Center(child: CircularProgressIndicator())
            : prompts.isEmpty
            ? const EmptyStateView(
                icon: Icons.folder_open_rounded,
                title: 'This group is empty',
                message: 'Add prompts to it from the editor.',
              )
            : CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.gutter,
                      AppSpacing.sm,
                      AppSpacing.gutter,
                      AppSpacing.xl,
                    ),
                    sliver: PromptCollectionSliver(
                      prompts: prompts,
                      viewMode: _controller.viewMode,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
