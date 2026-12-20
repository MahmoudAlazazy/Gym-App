import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/program_detail_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/frozen_clock.dart';

/// One program, week by week.
///
/// The screen reads its program and its sessions from the feature containers the
/// scope fills, so it is pumped with the demo wiring and asked what it shows.

final DateTime _now = DateTime(2026, 12, 14, 18, 30);

Widget _app(DemoBackend backend) => AppScope.demo(
      backend: backend,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const ProgramDetailScreen(programId: 'p1'),
      ),
    );

void main() {
  freezeClock();

  testWidgets('it opens on the program it was given, at its first week', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final backend = DemoBackend(instant: true, at: _now);
    final programs = await backend.loadPrograms();
    await tester.pumpWidget(_app(backend));
    await tester.pumpAndSettle();

    final shown = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').join(' | ');
    expect(shown.contains(programs.first.title), isTrue,
        reason: 'the program it was opened for is the one it names');
  });

  testWidgets('a week is a rail the coach can move along', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now)));
    await tester.pumpAndSettle();

    // The weeks are drawn as chips above the timeline; the first is open.
    final weeks = find.textContaining('أسبوع');
    expect(weeks.evaluate().isNotEmpty, isTrue, reason: 'the weeks are on screen');
  });
}
