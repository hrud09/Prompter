import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../data/repositories/prompt_repository.dart';
import '../../../models/prompt.dart';
import '../../../shared/utils/haptics.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../prompt_editor/widgets/new_group_sheet.dart';
import '../controllers/groups_controller.dart';
import '../controllers/prompts_controller.dart';
import '../widgets/group_filter_bar.dart';
import '../widgets/group_manage_sheet.dart';
import '../widgets/prompt_card.dart';
import '../widgets/prompt_collection_sliver.dart';
import '../widgets/prompt_search_field.dart';

/// Max content width on large screens.
const double _maxContentWidth = 1080;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.scrollController, this.searchFocusNode});

  /// Supplied by the shell so re-tapping the tab can scroll to top.
  final ScrollController? scrollController;
  final FocusNode? searchFocusNode;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode = widget.searchFocusNode ?? FocusNode();
  late final ScrollController _scrollController =
      widget.scrollController ?? ScrollController();
  late final PromptsController _prompts;

  @override
  void initState() {
    super.initState();
    _prompts = context.read<PromptsController>();
    _searchController = TextEditingController(text: _prompts.query);
    _prompts.addListener(_syncSearchText);
  }

  /// Keeps the field in step when filters are cleared elsewhere.
  void _syncSearchText() {
    final String query = _prompts.query;
    if (_searchController.text != query) {
      _searchController.text = query;
    }
  }

  @override
  void dispose() {
    _prompts.removeListener(_syncSearchText);
    _searchController.dispose();
    if (widget.searchFocusNode == null) {
      _searchFocusNode.dispose();
    }
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<PromptsController>().clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    final PromptsController controller = context.watch<PromptsController>();
    final List<Prompt> prompts = controller.prompts;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _searchFocusNode.requestFocus,
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _searchFocusNode.requestFocus,
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): () =>
            AppRouter.createPrompt(context),
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () =>
            AppRouter.createPrompt(context),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double hPad = math.max(
                  AppSpacing.gutter,
                  (constraints.maxWidth - _maxContentWidth) / 2,
                );
                return RefreshIndicator(
                  onRefresh: controller.load,
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: <Widget>[
                      SliverAppBar(
                        pinned: true,
                        titleSpacing: hPad,
                        toolbarHeight: 64,
                        title: Text(
                          'Prompts',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        actions: <Widget>[
                          IconButton(
                            tooltip: 'Import prompts from file',
                            icon: const Icon(Icons.file_upload_outlined),
                            onPressed: () {
                              Haptics.selection();
                              AppRouter.importPromptsFromFile(context);
                            },
                          ),
                          _SortButton(controller: controller),
                          _ViewModeButton(controller: controller),
                          SizedBox(width: hPad - AppSpacing.sm),
                        ],
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          hPad,
                          AppSpacing.xs,
                          hPad,
                          AppSpacing.xs,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: PromptSearchField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            onChanged: controller.search,
                            onClear: _clearSearch,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Consumer<GroupsController>(
                          builder:
                              (
                                BuildContext context,
                                GroupsController groups,
                                Widget? child,
                              ) {
                                return GroupFilterBar(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: hPad,
                                  ),
                                  groups: groups.groups,
                                  selectedGroupId: controller.groupFilter,
                                  favoritesOnly: controller.favoritesOnly,
                                  onSelectGroup: controller.filterByGroup,
                                  onFavoritesChanged:
                                      controller.setFavoritesOnly,
                                  onCreate: () => showNewGroupSheet(context),
                                  onManage: (group) =>
                                      showGroupManageSheet(context, group),
                                );
                              },
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppSpacing.sm),
                      ),
                      ..._buildContent(context, controller, prompts, hPad),
                      const SliverToBoxAdapter(child: SizedBox(height: 112)),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildContent(
    BuildContext context,
    PromptsController controller,
    List<Prompt> prompts,
    double hPad,
  ) {
    if (controller.isLoading) {
      return <Widget>[
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          sliver: SliverToBoxAdapter(
            child: Shimmer(
              child: Column(
                children: List<Widget>.generate(
                  4,
                  (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: PromptCardSkeleton(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ];
    }

    final String? errorMessage = controller.errorMessage;
    if (errorMessage != null && prompts.isEmpty) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyStateView(
            icon: Icons.cloud_off_rounded,
            title: 'Something went wrong',
            message: errorMessage,
            action: FilledButton(
              onPressed: controller.load,
              child: const Text('Try again'),
            ),
          ),
        ),
      ];
    }

    if (prompts.isEmpty) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: controller.isFiltered
              ? EmptyStateView(
                  icon: controller.favoritesOnly && !controller.isSearching
                      ? Icons.star_outline_rounded
                      : Icons.search_off_rounded,
                  title: controller.favoritesOnly && !controller.isSearching
                      ? 'No favorites yet'
                      : 'No matches',
                  message: controller.favoritesOnly && !controller.isSearching
                      ? 'Swipe a prompt to the right, or tap its star, to keep it here.'
                      : 'Nothing matches your search or filters.',
                  action: OutlinedButton(
                    onPressed: () {
                      Haptics.selection();
                      controller.clearFilters();
                    },
                    child: const Text('Clear filters'),
                  ),
                )
              : EmptyStateView(
                  icon: Icons.auto_awesome_rounded,
                  title: 'No prompts yet',
                  message:
                      'Save your best prompts with their images and settings, '
                      'and find them again in seconds.',
                  action: FilledButton.icon(
                    onPressed: () => AppRouter.createPrompt(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create Prompt'),
                  ),
                ),
        ),
      ];
    }

    return <Widget>[
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: hPad),
        sliver: PromptCollectionSliver(
          prompts: prompts,
          viewMode: controller.viewMode,
        ),
      ),
    ];
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.controller});

  final PromptsController controller;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<PromptSort>(
      tooltip: 'Sort',
      icon: const Icon(Icons.swap_vert_rounded),
      initialValue: controller.sort,
      onSelected: (PromptSort sort) {
        Haptics.selection();
        controller.setSort(sort);
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<PromptSort>>[
        for (final PromptSort sort in PromptSort.values)
          CheckedPopupMenuItem<PromptSort>(
            value: sort,
            checked: sort == controller.sort,
            child: Text(sort.label),
          ),
      ],
    );
  }
}

class _ViewModeButton extends StatelessWidget {
  const _ViewModeButton({required this.controller});

  final PromptsController controller;

  @override
  Widget build(BuildContext context) {
    final bool isGrid = controller.viewMode == LibraryViewMode.grid;
    return IconButton(
      tooltip: isGrid ? 'List view' : 'Grid view',
      onPressed: () {
        Haptics.selection();
        controller.setViewMode(
          isGrid ? LibraryViewMode.list : LibraryViewMode.grid,
        );
      },
      icon: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.base),
        transitionBuilder: (Widget child, Animation<double> animation) =>
            RotationTransition(
              turns: Tween<double>(begin: 0.75, end: 1).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            ),
        child: Icon(
          isGrid ? Icons.view_agenda_outlined : Icons.grid_view_rounded,
          key: ValueKey<bool>(isGrid),
        ),
      ),
    );
  }
}
