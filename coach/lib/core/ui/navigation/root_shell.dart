import 'package:flutter/material.dart';

import '../../../features/auth/presentation/session_controller.dart';
import '../../../features/chat/presentation/chat_controllers.dart';
import '../../../features/chat/presentation/screens/conversations_screen.dart';
import '../../../features/clients/presentation/clients_controller.dart';
import '../../../features/clients/presentation/screens/clients_screen.dart';
import '../../../features/home/presentation/home_controller.dart';
import '../../../features/home/presentation/screens/home_screen.dart';
import '../../../features/meals/presentation/meals_controller.dart';
import '../../../features/meals/presentation/screens/meal_library_screen.dart';
import '../../../features/profile/presentation/profile_controller.dart';
import '../../../features/profile/presentation/screens/profile_screen.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../di/app_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../../../features/chat/di/chat_module.dart';

/// One root tab: its icon, its label, and the screen it shows.
class RootTab {
  const RootTab({required this.icon, required this.label, required this.screen});

  final IconData icon;
  final String label;
  final Widget screen;
}

/// Marks a subtree as living inside a root tab, so a screen can tell that it is
/// not a pushed page.
class RootTabScope extends InheritedWidget {
  const RootTabScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RootTabScope>() != null;

  @override
  bool updateShouldNotify(RootTabScope oldWidget) => false;
}

/// The shell every tab lives in: one bottom bar, five siblings swapped in
/// place, each keeping its scroll position and its state.
class RootShell extends StatefulWidget {
  const RootShell({super.key, required this.session, required this.title});

  final SessionController session;
  final String title;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  HomeController? _home;
  ClientsController? _clients;
  MealsController? _meals;
  ConversationsController? _conversations;
  ProfileController? _profile;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The repositories come from an inherited scope, so they are read here and
    // not in initState: reading an inherited widget during initState is an
    // error, and it is the kind of error that only shows up when the shell is
    // mounted by a test rather than by the app's own route.
    if (_home != null) return;
    final scope = AppScope.of(context);
    _home = HomeController(
      clients: scope.clients,
      assignments: scope.assignments,
      meals: scope.meals,
      apiHome: scope.home,
      clock: scope.clock,
    )..load();
    _clients = ClientsController(scope.clients)..load();
    _meals = MealsController(scope.meals)..load();
    _conversations = chatContainer<ConversationsController>()..load();
    _profile = ProfileController(widget.session);
  }

  @override
  void dispose() {
    _home?.dispose();
    _clients?.dispose();
    _meals?.dispose();
    _conversations?.dispose();
    _profile?.dispose();
    super.dispose();
  }

  /// Coming back to a tab re-reads it: a number on the dashboard must not be
  /// older than the last time he looked at it.
  void _select(int index) {
    setState(() => _index = index);
    switch (index) {
      case 0:
        _home?.load();
      case 1:
        _clients?.load();
      case 2:
        _meals?.load();
      case 3:
        _conversations?.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final home = _home;
    final clients = _clients;
    final meals = _meals;
    final conversations = _conversations;
    final profile = _profile;
    if (home == null || clients == null || meals == null || conversations == null || profile == null) {
      return const SizedBox.shrink();
    }
    final tabs = <RootTab>[
      RootTab(
        icon: Icons.dashboard_outlined,
        label: l.navHome,
        screen: HomeScreen(
          controller: home,
          session: widget.session,
          demo: scope.demo,
          // The chat shortcut on the dashboard is a door to the chat tab. Without
          // this it was a button that looked live and did nothing.
          onOpenChat: () => _select(3),
          // "Manage clients" and the banner are doors to the clients tab, for
          // the same reason: a tile that looks live must do something.
          onOpenClients: () => _select(1),
        ),
      ),
      RootTab(
        icon: Icons.people_outline_rounded,
        label: l.navClients,
        screen: ClientsScreen(controller: clients, demo: scope.demo),
      ),
      RootTab(
        icon: Icons.restaurant_menu_rounded,
        label: l.navMeals,
        screen: MealLibraryScreen(controller: meals, demo: scope.demo),
      ),
      RootTab(
        icon: Icons.chat_bubble_outline_rounded,
        label: l.navChat,
        screen: ConversationsScreen(controller: conversations, demo: scope.demo),
      ),
      RootTab(
        icon: Icons.person_outline_rounded,
        label: l.navProfile,
        screen: ProfileScreen(controller: profile, session: widget.session, demo: scope.demo),
      ),
    ];

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) setState(() => _index = 0);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: RootTabScope(
          child: IndexedStack(
            index: _index,
            children: [for (final tab in tabs) tab.screen],
          ),
        ),
        bottomNavigationBar: _bar(context, tabs),
      ),
    );
  }

  Widget _bar(BuildContext context, List<RootTab> tabs) {
    return Container(
      // The view's own inset, not the padding something above may have already
      // consumed: the bar has to clear the home indicator on a real phone.
      height: 64 + MediaQuery.viewPaddingOf(context).bottom,
      padding: EdgeInsets.only(bottom: MediaQuery.viewPaddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: Color(0xFF0A0A0A),
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < tabs.length; i++)
            GestureDetector(
              key: ValueKey<String>('nav-$i'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _select(i),
              child: Semantics(
                button: true,
                selected: i == _index,
                label: tabs[i].label,
                child: SizedBox(
                  width: 66,
                  height: 56,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        tabs[i].icon,
                        size: 22,
                        color: i == _index ? AppColors.red : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tabs[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.navLabel.copyWith(
                          fontSize: 10,
                          color: i == _index ? AppColors.red : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
