import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/frozen_clock.dart';

/// The coach's decision on a client's numbers: a suggestion is shown with the
/// inputs it came from, and approving it makes it the target the client is on.
final DateTime _now = DateTime(2026, 12, 14, 18, 30);

Widget _app(DemoBackend backend, String clientId) => AppScope.demo(
      backend: backend,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ClientDetailScreen(clientId: clientId),
      ),
    );

void main() {
  freezeClock();
  testWidgets('a suggestion is shown with its inputs, and approving it makes it his target',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now), 'c1'));
    await tester.pumpAndSettle();

    expect(find.text('Waiting for your approval'), findsOneWidget);
    expect(find.text('2450 kcal'), findsOneWidget);
    expect(find.text('P 150 · C 268 · F 68'), findsOneWidget);
    // The inputs the coach judges the numbers by, not just the numbers.
    expect(find.text('Worked out from'), findsOneWidget);
    expect(find.text('Goal: Build muscle'), findsOneWidget);
    expect(find.text('Weight: 78 kg'), findsOneWidget);
    expect(find.text('Height: 178 cm'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('targets-action')));
    await tester.pumpAndSettle();

    // The sheet arrives filled in with the suggestion, so approving is a read
    // and a press rather than six numbers typed by hand.
    final kcal = tester.widget<TextField>(find.descendant(
      of: find.byKey(const ValueKey<String>('target-kcal')),
      matching: find.byType(TextField),
    ));
    expect(kcal.controller?.text, '2450');

    await tester.tap(find.byKey(const ValueKey<String>('target-save')));
    await tester.pumpAndSettle();

    expect(find.text('Approved. He sees them now.'), findsOneWidget);
    expect(find.text('Waiting for your approval'), findsNothing);
    expect(find.text('Approved'), findsWidgets);
    expect(find.text('2450 kcal'), findsOneWidget);
  });

  testWidgets('a client on approved numbers shows them, and offers a change', (tester) async {
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now), 'c2'));
    await tester.pumpAndSettle();

    expect(find.text('1900 kcal'), findsOneWidget);
    expect(find.text('P 165 · C 150 · F 58'), findsOneWidget);
    expect(find.text('Fibre (g): 32 g'), findsOneWidget);
    expect(find.text('Change the numbers'), findsOneWidget);
    expect(find.text('Waiting for your approval'), findsNothing);
  });
}
