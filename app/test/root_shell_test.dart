import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/root_shell.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';

Widget _tab(String name) => Scaffold(
      body: Center(child: Text(name)),
      // A root tab has no back arrow: the shell is the root.
      appBar: null,
    );

void main() {
  Widget host() => MaterialApp(
        theme: AppTheme.dark,
        home: RootShell(tabs: [
          RootTab(
              icon: Icons.home_rounded,
              label: 'Home',
              screen: _tab('HOME SCREEN')),
          RootTab(
              icon: Icons.assignment_outlined,
              label: 'Plans',
              screen: _tab('PLANS SCREEN')),
          RootTab(
              icon: Icons.bar_chart_rounded,
              label: 'Progress',
              screen: _tab('PROGRESS SCREEN')),
          RootTab(
              icon: Icons.chat_bubble_outline_rounded,
              label: 'Chat',
              screen: _tab('CHAT SCREEN')),
          RootTab(
              icon: Icons.person_outline_rounded,
              label: 'Profile',
              screen: _tab('PROFILE SCREEN')),
        ]),
      );

  testWidgets('every tab reaches every other tab with the bar still there',
      (tester) async {
    tester.view.physicalSize = const Size(720, 1500);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host());
    await tester.pump();

    const names = ['Home', 'Plans', 'Progress', 'Chat', 'Profile'];
    for (var from = 0; from < names.length; from++) {
      await tester.tap(find.text(names[from]).last);
      await tester.pump();
      expect(find.text('${names[from].toUpperCase()} SCREEN'), findsOneWidget,
          reason: 'tab $from did not open');
      for (var to = 0; to < names.length; to++) {
        if (to == from) continue;
        await tester.tap(find.text(names[to]).last);
        await tester.pump();
        expect(find.text('${names[to].toUpperCase()} SCREEN'), findsOneWidget,
            reason: '$from -> $to did not land on the tab');
        // The bar is still on screen on every landing.
        expect(find.text('Home'), findsWidgets);
      }
    }
  });

  testWidgets('a tab keeps its state when you leave it and come back',
      (tester) async {
    tester.view.physicalSize = const Size(720, 1500);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    var builds = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: RootShell(tabs: [
        RootTab(
          icon: Icons.home_rounded,
          label: 'Home',
          screen: Builder(builder: (_) {
            builds++;
            return Text('HOME BUILDS $builds');
          }),
        ),
        const RootTab(
            icon: Icons.bar_chart_rounded,
            label: 'Progress',
            screen: Text('P')),
      ]),
    ));
    await tester.pump();
    expect(find.text('HOME BUILDS 1'), findsOneWidget);
    await tester.tap(find.text('Progress').last);
    await tester.pump();
    await tester.tap(find.text('Home').last);
    await tester.pump();
    // An IndexedStack keeps the subtree alive, so it is not rebuilt from zero.
    expect(find.text('HOME BUILDS 1'), findsOneWidget,
        reason: 'the home tab was rebuilt when it came back');
  });
}
