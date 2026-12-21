import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/sessions/presentation/screens/session_schedule_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';

/// The screen that books a session, drawn at the width of a narrow phone.
///
/// A screen that renders here is one that does not overflow: the test fails on
/// a layout exception, not only on a missing string.
void main() {
  freezeClock();

  Future<void> open(
    WidgetTester tester,
    DemoBackend backend, {
    Locale locale = const Locale('ar'),
    void Function(Object? result)? onPopped,
  }) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppScope(
      coach: backend,
      application: backend,
      clients: backend,
      programs: backend,
      sessions: backend,
      assignments: backend,
      meals: backend,
      barcode: backend,
      chat: backend,
      demo: true,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  final result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute<bool>(
                        builder: (_) => const SessionScheduleScreen()),
                  );
                  onPopped?.call(result);
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// The screen's own copy, in the language it was opened in.
  late AppLocalizations l;

  testWidgets('opens with the clients, the three durations and the workout',
      (tester) async {
    await open(tester, DemoBackend(instant: true, at: testMoment));
    l = await AppLocalizations.delegate.load(const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.text(l.newSession), findsOneWidget);
    expect(find.text(l.scheduleSessionAction), findsOneWidget);
    // The demo backend has five clients and four templates: the pickers are
    // drawn from the repositories, not from a hard-coded list.
    expect(find.text('أحمد سيد'), findsOneWidget);
    for (final minutes in const [45, 60, 90]) {
      expect(find.text(l.durationChip(minutes)), findsOneWidget);
    }
    expect(find.text(l.schedulePickWorkout), findsOneWidget);
  });

  testWidgets('refuses to book until a client is chosen', (tester) async {
    final backend = DemoBackend(instant: true, at: testMoment);
    await open(tester, backend);
    l = await AppLocalizations.delegate.load(const Locale('ar'));

    await tester.tap(find.text(l.scheduleSessionAction));
    await tester.pumpAndSettle();

    expect(find.text(l.scheduleClientRequired), findsOneWidget);
    expect(await backend.bookedSessions(), isEmpty,
        reason: 'nothing is booked without a client');
    expect(tester.takeException(), isNull);
  });

  testWidgets('books the session the coach filled in', (tester) async {
    final backend = DemoBackend(instant: true, at: testMoment);
    Object? popped;
    await open(tester, backend, onPopped: (result) => popped = result);
    l = await AppLocalizations.delegate.load(const Locale('ar'));

    await tester.tap(find.text('أحمد سيد'));
    await tester.pumpAndSettle();
    // The place chips sit below the fold on a narrow phone, so the list is
    // scrolled the way a coach would scroll it.
    await tester.scrollUntilVisible(find.text(l.scheduleOnline), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text(l.scheduleOnline));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.scheduleSessionAction));
    await tester.pumpAndSettle();

    final booked = await backend.bookedSessions();
    expect(booked, hasLength(1));
    expect(booked.single.clientName, 'أحمد سيد');
    expect(booked.single.minutes, 60, reason: 'the chosen duration is the one saved');
    expect(booked.single.location, l.scheduleOnline,
        reason: 'the place the coach tapped is the one saved');
    expect(popped, isTrue, reason: 'the screen closes with the booking made');
    expect(tester.takeException(), isNull);
  });

  testWidgets('draws the same screen in English', (tester) async {
    await open(tester, DemoBackend(instant: true, at: testMoment), locale: const Locale('en'));
    l = await AppLocalizations.delegate.load(const Locale('en'));

    expect(find.text(l.scheduleSessionAction), findsOneWidget);
    expect(find.text(l.scheduleWhen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
