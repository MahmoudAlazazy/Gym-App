import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// One root tab: its icon, its label, and the screen it shows.
class RootTab {
  const RootTab({
    required this.icon,
    required this.label,
    required this.screen,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Widget screen;

  /// What tapping the tab does, when it is not "show this tab's screen": the
  /// first tab is the way out to the coaches list until a coach is chosen.
  final VoidCallback? onTap;
}

/// Marks a subtree as living inside a root tab, so a screen can tell that it
/// is not a pushed page and drop its back arrow.
class RootTabScope extends InheritedWidget {
  const RootTabScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RootTabScope>() != null;

  @override
  bool updateShouldNotify(RootTabScope oldWidget) => false;
}

/// The shell every root tab lives in: one bottom bar, five or four siblings,
/// swapped in place.
///
/// The tabs sit in an [IndexedStack], so each one keeps its state and its
/// scroll position when the client moves away and comes back, and no tab is
/// pushed on top of another. Before this, every tab was a pushed page with a
/// back arrow, so tapping a tab and going back landed on home instead of
/// moving between tabs.
class RootShell extends StatefulWidget {
  const RootShell({
    super.key,
    required this.tabs,
    this.initialIndex = 0,
    this.floatingAction,
  });

  final List<RootTab> tabs;
  final int initialIndex;

  /// A button that floats above the bar rather than sitting in it: the way to
  /// the coach's chat, which is one action and not a fifth place to be.
  final Widget? floatingAction;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  late int _index = widget.initialIndex.clamp(0, widget.tabs.length - 1);

  /// True while a page is moving under the button: it hides for that moment and
  /// comes back when the page stops.
  bool _scrolling = false;

  void _setScrolling(bool value) {
    if (_scrolling == value) return;
    setState(() => _scrolling = value);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back on a root tab leaves the tab, it does not drop the whole shell on
      // top of home: the tabs are siblings, not a stack.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) setState(() => _index = 0);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        // The page runs all the way down to the bar, and the round chat button
        // floats over it. It takes no strip of its own, and it steps out of the
        // way while the page is moving, so it never sits on a card that is
        // being read.
        body: Stack(
          children: [
            Positioned.fill(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollStartNotification) _setScrolling(true);
                  if (notification is ScrollEndNotification) _setScrolling(false);
                  return false;
                },
                child: RootTabScope(
                  child: IndexedStack(
                    index: _index,
                    children: [for (final tab in widget.tabs) tab.screen],
                  ),
                ),
              ),
            ),
            if (widget.floatingAction != null)
              PositionedDirectional(
                end: 16,
                bottom: 12,
                child: IgnorePointer(
                  ignoring: _scrolling,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 180),
                    offset: _scrolling ? const Offset(0, 0.4) : Offset.zero,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: _scrolling ? 0 : 1,
                      child: widget.floatingAction,
                    ),
                  ),
                ),
              ),
          ],
        ),
        bottomNavigationBar: _bar(context),
      ),
    );
  }

  Widget _bar(BuildContext context) {
    return Container(
      height: 64 + MediaQuery.of(context).padding.bottom,
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: Color(0xFF0A0A0A),
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < widget.tabs.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.tabs[i].onTap ?? () => setState(() => _index = i),
                child: Semantics(
                  button: true,
                  selected: i == _index,
                  label: widget.tabs[i].label,
                  // Equal shares of the bar, not a fixed 64: the coaches tab
                  // makes six, and six fixed cells overflow a narrow phone.
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          widget.tabs[i].icon,
                          size: 23,
                          color: i == _index
                              ? AppColors.red
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(height: 4),
                        // One line, scaled down to fit if it must be: a label
                        // broken in the middle of a word ("خطط" over "ي") is not
                        // a label, and a cut one is not either.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.tabs[i].label,
                            maxLines: 1,
                            softWrap: false,
                            textAlign: TextAlign.center,
                            style: AppTypography.navLabel.copyWith(
                              fontSize: 10.5,
                              height: 1.05,
                              color: i == _index
                                  ? AppColors.red
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The client's six tabs, in the order he set: Home, the coaches directory, the
/// plan, progress, the library, his profile. Home is the first tab and the one
/// the app opens on.
List<RootTab> clientTabs({
  required Widget home,
  required Widget coaches,
  required Widget plan,
  required Widget progress,
  required Widget library,
  required Widget profile,
  required AppLocalizations l,
}) =>
    [
      RootTab(icon: Icons.home_rounded, label: l.navHome, screen: home),
      RootTab(
          icon: Icons.people_outline_rounded,
          label: l.allCoaches,
          screen: coaches),
      RootTab(icon: Icons.assignment_outlined, label: l.navPlans, screen: plan),
      RootTab(
          icon: Icons.bar_chart_rounded,
          label: l.navProgress,
          screen: progress),
      // The library sits where the chat tab used to: the chat is one action,
      // and it lives on the round button above the bar.
      RootTab(
          icon: Icons.fitness_center_rounded,
          label: l.navLibrary,
          screen: library),
      RootTab(
          icon: Icons.person_outline_rounded,
          label: l.navProfile,
          screen: profile),
    ];

/// The coach's four tabs. Plans is left out until he asks for it.
List<RootTab> coachTabs({
  required Widget home,
  required Widget clients,
  required Widget chat,
  required Widget profile,
  required AppLocalizations l,
}) =>
    [
      RootTab(icon: Icons.home_rounded, label: l.navHome, screen: home),
      RootTab(
          icon: Icons.people_outline_rounded,
          label: l.navClients,
          screen: clients),
      RootTab(
          icon: Icons.chat_bubble_outline_rounded,
          label: l.navChat,
          screen: chat),
      RootTab(
          icon: Icons.person_outline_rounded,
          label: l.navProfile,
          screen: profile),
    ];
