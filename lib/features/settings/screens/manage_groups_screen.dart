import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/prompt_group.dart';
import '../../../shared/widgets/adaptive_body.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../prompt_editor/widgets/new_group_sheet.dart';
import '../../prompts/controllers/groups_controller.dart';
import '../../prompts/widgets/group_manage_sheet.dart';

class ManageGroupsScreen extends StatelessWidget {
  const ManageGroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<PromptGroup> groups = context.watch<GroupsController>().groups;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Groups'),
        actions: <Widget>[
          IconButton(
            tooltip: 'New group',
            onPressed: () => showNewGroupSheet(context),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: AdaptiveBody(
        child: groups.isEmpty
            ? EmptyStateView(
                icon: Icons.folder_outlined,
                title: 'No groups yet',
                message:
                    'Groups help you sort prompts by project, model or style.',
                action: FilledButton.icon(
                  onPressed: () => showNewGroupSheet(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New group'),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                itemCount: groups.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const Divider(height: 1, indent: 64),
                itemBuilder: (BuildContext context, int index) {
                  final PromptGroup group = groups[index];
                  final Color color = AppPalette.groupColor(
                    group.id,
                    colorIndex: group.colorIndex,
                  );
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: color.withValues(alpha: 0.15),
                      child: Icon(Icons.folder_rounded, size: 18, color: color),
                    ),
                    title: Text(group.name),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => showGroupManageSheet(context, group),
                  );
                },
              ),
      ),
    );
  }
}
