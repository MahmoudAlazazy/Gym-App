import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/session/coach_gate.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/frozen_clock.dart';

/// The states that are easy to get wrong because nobody looks at them: a coach
/// with nothing yet, and a read that failed. A failure must never look like an
/// empty list, and an empty list must never look like a failure.
final DateTime _now = DateTime(2026, 12, 14, 18, 30);

Widget _app(DemoBackend backend) => AppScope.demo(
      backend: backend,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const CoachGate(),
      ),
    );

void main() {
  freezeClock();
  // The walkthrough runs once per install, before sign-in. These tests are
  // about what comes after it, so they start as a coach who has seen it.
  setUp(() => SharedPreferences.setMockInitialValues({'coach_walkthrough_seen': true}));

  testWidgets('a coach with nothing yet sees zeros and empty states', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now, empty: true)));
    await tester.pumpAndSettle();

    // A day with nothing booked says that once, in the day's own card; the
    // client count moved to the clients tab when the dashboard was drawn again.
    expect(find.textContaining('لا حصص اليوم'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('nav-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('لا يوجد عميل باشتراك شغّال'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('nav-2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('مكتبتك فاضية'), findsOneWidget);
  });

  testWidgets('a failed read says so and retries', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now, failReads: true)));
    await tester.pumpAndSettle();

    // A failure is not an empty dashboard: it says the read did not come back.
    expect(find.text('مقدرتش أحمّل'), findsWidgets);
    expect(find.text('جرّب تاني'), findsWidgets);
    await tester.tap(find.text('جرّب تاني').first);
    await tester.pumpAndSettle();
    expect(find.text('مقدرتش أحمّل'), findsWidgets);
  });
}
