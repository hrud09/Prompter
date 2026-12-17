import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../shared/utils/haptics.dart';
import '../../prompts/screens/home_screen.dart';
import '../../settings/screens/settings_screen.dart';

/// Top-level navigation: a bottom bar on phones, a side rail on wider
/// screens, and a "New prompt" button on the library.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const double _railBreakpoint = 720;

  final ScrollController _homeScroll = ScrollController();
  final FocusNode _searchFocus = FocusNode();
  late final List<Widget> _sections = <Widget>[
    HomeScreen(scrollController: _homeScroll, searchFocusNode: _searchFocus),
    const SettingsScreen(),
  ];

  int _currentIndex = 0;
  bool _fabExtended = true;

  @override
  void dispose() {
    _homeScroll.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _select(int index) {
    Haptics.selection();
    if (index == _currentIndex) {
      _handleReselect(index);
      return;
    }
    setState(() => _currentIndex = index);
  }

  /// Re-tapping Prompts scrolls to the top, and a second tap focuses search.
  void _handleReselect(int index) {
    if (index != 0 || !_homeScroll.hasClients) {
      return;
    }
    if (_homeScroll.offset > 0) {
      _homeScroll.animateTo(
        0,
        duration: AppMotion.slow,
        curve: AppMotion.emphasized,
      );
    } else {
      _searchFocus.requestFocus();
    }
  }

  bool _onScroll(UserScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final bool extend = switch (notification.direction) {
      ScrollDirection.reverse => false,
      ScrollDirection.forward => true,
      ScrollDirection.idle => _fabExtended,
    };
    if (extend != _fabExtended) {
      setState(() => _fabExtended = extend);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final bool useRail = MediaQuery.sizeOf(context).width >= _railBreakpoint;
    final Widget body = NotificationListener<UserScrollNotification>(
      onNotification: _onScroll,
      child: IndexedStack(index: _currentIndex, children: _sections),
    );
    final Widget? fab = _currentIndex == 0
        ? _NewPromptFab(
            extended: _fabExtended || useRail,
            onPressed: () => AppRouter.createPrompt(context),
          )
        : null;

    if (useRail) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            NavigationRail(
              selectedIndex: _currentIndex,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              groupAlignment: -0.85,
              destinations: const <NavigationRailDestination>[
                NavigationRailDestination(
                  icon: Icon(Icons.auto_awesome_mosaic_outlined),
                  selectedIcon: Icon(Icons.auto_awesome_mosaic_rounded),
                  label: Text('Prompts'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: Text('Settings'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: body),
          ],
        ),
        floatingActionButton: fab,
      );
    }

    return Scaffold(
      body: body,
      floatingActionButton: fab,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _select,
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_mosaic_outlined),
              selectedIcon: Icon(Icons.auto_awesome_mosaic_rounded),
              label: 'Prompts',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

/// Extended FAB whose label slides away while scrolling down.
class _NewPromptFab extends StatelessWidget {
  const _NewPromptFab({required this.extended, required this.onPressed});

  final bool extended;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Duration duration = AppMotion.of(context, AppMotion.base);
    return FloatingActionButton.extended(
      heroTag: 'new-prompt-fab',
      onPressed: onPressed,
      tooltip: extended ? null : 'New prompt',
      extendedPadding: EdgeInsets.symmetric(horizontal: extended ? 20 : 16),
      extendedIconLabelSpacing: 0,
      icon: const Icon(Icons.add_rounded),
      label: AnimatedSize(
        duration: duration,
        curve: AppMotion.standard,
        child: extended
            ? const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Text('New prompt'),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}
