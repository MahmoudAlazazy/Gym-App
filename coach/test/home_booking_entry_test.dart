import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/ui/widgets/script_text.dart';
import 'package:fit_club_coach/features/home/presentation/widgets/home_overview_card.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';

/// The day card is where a session is both read and booked.
void main() {
  freezeClock();

  Future<void> pump(
    WidgetTester tester, {
    Assignment? next,
    VoidCallback? onSchedule,
  }) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: SingleChildScrollView(
          child: HomeOverviewCard(
            today: const [],
            minutes: 0,
            next: next,
            onSchedule: onSchedule,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Finder scriptLine(String needle) => find.byWidgetPredicate(
        (widget) => widget is ScriptText && widget.text.contains(needle),
      );

  testWidgets('books a session from the day card', (tester) async {
    var opened = 0;
    await pump(tester, onSchedule: () => opened++);
    final l = await AppLocalizations.delegate.load(const Locale('ar'));

    await tester.tap(find.text(l.scheduleShort));
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('names the next session when it is not today', (tester) async {
    await pump(
      tester,
      next: Assignment(
        id: 'a-1',
        clientId: 'c-1',
        clientName: 'أحمد سيد',
        title: 'Push Day',
        scheduledFor: DateTime(2026, 12, 21, 18, 0),
        status: 'scheduled',
      ),
      onSchedule: () {},
    );
    final l = await AppLocalizations.delegate.load(const Locale('ar'));

    expect(scriptLine(l.nextSessionLabel), findsOneWidget);
    expect(scriptLine('أحمد سيد'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not repeat a session that is already in today', (tester) async {
    await pump(
      tester,
      next: Assignment(
        id: 'a-1',
        clientId: 'c-1',
        clientName: 'أحمد سيد',
        title: 'Push Day',
        scheduledFor: DateTime(2026, 12, 19, 18, 0),
        status: 'scheduled',
      ),
      onSchedule: () {},
    );
    final l = await AppLocalizations.delegate.load(const Locale('ar'));

    expect(scriptLine(l.nextSessionLabel), findsNothing);
  });
}
