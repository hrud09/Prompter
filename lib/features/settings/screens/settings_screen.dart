import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_info.dart';
import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../data/repositories/prompt_repository.dart';
import '../../../shared/services/prompt_export_service.dart';
import '../../../shared/utils/haptics.dart';
import '../../../shared/widgets/adaptive_body.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/section_label.dart';
import '../../prompts/controllers/groups_controller.dart';
import '../../prompts/controllers/prompts_controller.dart';
import '../controllers/theme_controller.dart';
import 'manage_groups_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isExporting = false;

  Future<void> _handleExportPrompts() async {
    if (_isExporting) {
      return;
    }
    setState(() => _isExporting = true);
    try {
      final PromptExportService exportService = context
          .read<PromptExportService>();
      final PromptExportResult result = await exportService.exportAllToDocx();
      if (!mounted) {
        return;
      }
      switch (result.status) {
        case PromptExportStatus.exported:
          final String label = result.promptCount == 1
              ? '1 prompt'
              : '${result.promptCount} prompts';
          Haptics.success();
          showAppSnackBar(
            context,
            'Exported $label to DOCX.',
            icon: Icons.download_done_rounded,
          );
        case PromptExportStatus.empty:
          showAppSnackBar(context, 'No prompts to export.', isError: true);
        case PromptExportStatus.cancelled:
          break;
      }
    } on PromptExportException catch (error) {
      if (mounted) {
        showAppSnackBar(context, error.message, isError: true);
      }
    } on Object {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not export prompts to a DOCX file.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final PromptsController prompts = context.watch<PromptsController>();
    final int groupCount = context.watch<GroupsController>().groups.length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.gutter,
        toolbarHeight: 64,
        title: Text('Settings', style: theme.textTheme.headlineSmall),
      ),
      body: AdaptiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.gutter,
            AppSpacing.sm,
            AppSpacing.gutter,
            AppSpacing.xl,
          ),
          children: <Widget>[
            const SectionLabel('Appearance'),
            Consumer<ThemeController>(
              builder:
                  (
                    BuildContext context,
                    ThemeController controller,
                    Widget? child,
                  ) {
                    return Row(
                      children: <Widget>[
                        for (final ThemeMode mode
                            in ThemeMode.values) ...<Widget>[
                          if (mode != ThemeMode.values.first)
                            const SizedBox(width: 12),
                          Expanded(
                            child: _ThemeTile(
                              mode: mode,
                              selected: controller.themeMode == mode,
                              onTap: () {
                                Haptics.selection();
                                controller.setThemeMode(mode);
                              },
                            ),
                          ),
                        ],
                      ],
                    );
                  },
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel('Library'),
            _SettingsGroup(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.swap_vert_rounded),
                  title: const Text('Sort prompts by'),
                  trailing: DropdownButtonHideUnderline(
                    child: DropdownButton<PromptSort>(
                      value: prompts.sort,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onChanged: (PromptSort? value) {
                        if (value != null) {
                          prompts.setSort(value);
                        }
                      },
                      items: <DropdownMenuItem<PromptSort>>[
                        for (final PromptSort sort in PromptSort.values)
                          DropdownMenuItem<PromptSort>(
                            value: sort,
                            child: Text(sort.label),
                          ),
                      ],
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.dashboard_outlined),
                  title: const Text('Layout'),
                  trailing: SegmentedButton<LibraryViewMode>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: const <ButtonSegment<LibraryViewMode>>[
                      ButtonSegment<LibraryViewMode>(
                        value: LibraryViewMode.list,
                        icon: Icon(Icons.view_agenda_outlined, size: 18),
                        tooltip: 'List',
                      ),
                      ButtonSegment<LibraryViewMode>(
                        value: LibraryViewMode.grid,
                        icon: Icon(Icons.grid_view_rounded, size: 18),
                        tooltip: 'Grid',
                      ),
                    ],
                    selected: <LibraryViewMode>{prompts.viewMode},
                    onSelectionChanged: (Set<LibraryViewMode> s) =>
                        prompts.setViewMode(s.first),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: const Text('Manage groups'),
                  subtitle: Text(
                    groupCount == 1 ? '1 group' : '$groupCount groups',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) =>
                          const ManageGroupsScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel('Data'),
            _SettingsGroup(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.file_upload_outlined),
                  title: const Text('Import Prompts'),
                  subtitle: const Text(
                    'Auto-sort from .docx, .pdf, .doc, .md, or .txt',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Haptics.selection();
                    AppRouter.importPromptsFromFile(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Export Prompts (.docx)'),
                  subtitle: const Text(
                    'All prompts, versions, inputs and images',
                  ),
                  enabled: !_isExporting,
                  onTap: _handleExportPrompts,
                  trailing: AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.base),
                    child: _isExporting
                        ? const SizedBox.square(
                            key: ValueKey<String>('busy'),
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Icon(
                            Icons.download_rounded,
                            key: ValueKey<String>('idle'),
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel('About'),
            _SettingsGroup(
              children: <Widget>[
                ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Container(
                      width: 40,
                      height: 40,
                      color: theme.colorScheme.primaryContainer,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  title: const Text(AppInfo.name),
                  subtitle: const Text('Your AI prompt library'),
                  trailing: Text(
                    'v${AppInfo.version}',
                    style: theme.textTheme.labelMedium,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.article_outlined),
                  title: const Text('Open-source licenses'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppInfo.name,
                    applicationVersion: AppInfo.version,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A card holding a list of settings rows, separated by dividers.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: AppPalette.of(context).cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1, indent: 56),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A small mock-up of the app in light, dark or split (system) colors.
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  String get _label => switch (mode) {
    ThemeMode.system => 'System',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    Widget preview(bool dark) {
      final Color bg = dark ? AppColors.ink900 : AppColors.slate50;
      final Color card = dark ? AppColors.ink700 : Colors.white;
      final Color line = dark ? AppColors.ink500 : AppColors.slate200;
      return Container(
        color: bg,
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(width: 28, height: 5, color: line),
            const SizedBox(height: 6),
            for (int i = 0; i < 2; i++)
              Container(
                height: 16,
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(3),
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Container(
                  width: 20,
                  height: 4,
                  color: i == 0 ? AppColors.electricBlue : line,
                ),
              ),
          ],
        ),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: '$_label theme',
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: <Widget>[
            AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.base),
              curve: AppMotion.standard,
              height: 76,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant,
                  width: selected ? 2.5 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: switch (mode) {
                ThemeMode.light => preview(false),
                ThemeMode.dark => preview(true),
                ThemeMode.system => Row(
                  children: <Widget>[
                    Expanded(child: ClipRect(child: preview(false))),
                    Expanded(child: ClipRect(child: preview(true))),
                  ],
                ),
              },
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Text(
                _label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
