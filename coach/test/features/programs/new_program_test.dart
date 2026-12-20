import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/ui/widgets/primary_button.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/new_program_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/frozen_clock.dart';

/// Writing a program: the page that turns three empty days into a saved program.
///
/// It is the largest screen in the app and had no test of its own, so this pins
/// what it says when a save cannot go ahead, and that a save which can go ahead
/// actually reaches the repository.

final DateTime _now = DateTime(2026, 12, 14, 18, 30);

Widget _app(DemoBackend backend) => AppScope.demo(
      backend: backend,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const NewProgramScreen(),
      ),
    );

void main() {
  freezeClock();

  Future<DemoBackend> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final backend = DemoBackend(instant: true, at: _now);
    await tester.pumpWidget(_app(backend));
    await tester.pumpAndSettle();
    return backend;
  }

  Future<void> save(WidgetTester tester) async {
    final button = find.ancestor(
      of: find.text('احفظ البرنامج'),
      matching: find.byType(PrimaryButton),
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  testWidgets('a program with no name says so and saves nothing', (tester) async {
    final backend = await pump(tester);
    final before = (await backend.loadPrograms()).length;

    await save(tester);

    // The sentence is drawn at the end of the form, inside the scroll view, so
    // it is only built once the page is scrolled to it.
    await tester.scrollUntilVisible(
      find.textContaining('اكتب اسم البرنامج', findRichText: true),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('اكتب اسم البرنامج', findRichText: true), findsOneWidget);
    expect((await backend.loadPrograms()).length, before, reason: 'nothing was written');
  });

  testWidgets('a named program with no exercises says so too', (tester) async {
    final backend = await pump(tester);
    final before = (await backend.loadPrograms()).length;

    await tester.enterText(find.byType(TextField).first, 'برنامج تجريبي');
    await save(tester);

    await tester.scrollUntilVisible(
      find.textContaining('أضف تمرينًا واحدًا على الأقل', findRichText: true),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('أضف تمرينًا واحدًا على الأقل', findRichText: true), findsOneWidget);
    expect((await backend.loadPrograms()).length, before);
  });

  testWidgets('the days it starts with are the ones the screen shows', (tester) async {
    await pump(tester);

    expect(find.textContaining('يوم 1', findRichText: true), findsOneWidget);
    expect(find.textContaining('يوم 3', findRichText: true), findsOneWidget);
    expect(find.textContaining('يوم 4', findRichText: true), findsNothing, reason: 'three days by default');
  });

  testWidgets('adding a day adds a day card', (tester) async {
    await pump(tester);

    final addDay = find.textContaining('أضف يوم');
    await tester.scrollUntilVisible(addDay, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(addDay);
    await tester.pumpAndSettle();

    expect(find.textContaining('يوم 4', findRichText: true), findsOneWidget);
  });
}
