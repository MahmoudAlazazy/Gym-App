import 'dart:async';

import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/session/coach_gate.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/frozen_clock.dart';

/// A refresh the server refused ends the session on the spot.
///
/// `ApiClient` clears the pair when it cannot refresh, and used to tell no one:
/// the coach stayed on a screen whose every call would now fail, and only the
/// next launch showed him sign-in. The client now announces it, the session
/// hears it, and the gate takes him back to the form.
void main() {
  freezeClock();
  setUp(() => SharedPreferences.setMockInitialValues({'coach_walkthrough_seen': true}));

  test('the session signs out when the refresh fails', () async {
    final expiry = StreamController<void>.broadcast();
    final session = SessionCubit(DemoBackend(instant: true), expired: expiry.stream);
    await session.restore();
    expect(session.stage, SessionStage.ready);

    expiry.add(null);
    await Future<void>.delayed(Duration.zero);

    expect(session.stage, SessionStage.signedOut);
    await expiry.close();
    await session.close();
  });

  testWidgets('a coach inside the app lands on sign-in, not on a dead screen',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppScope.demo(
      backend: DemoBackend(instant: true),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const CoachGate(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('إجمالي العملاء'), findsOneWidget);

    // He opens a screen on top of the dashboard.
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(navigator.push(MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: Center(child: Text('شاشة داخلية'))),
    )));
    await tester.pumpAndSettle();
    expect(find.text('شاشة داخلية'), findsOneWidget);

    // The app's own announcement: the one its client was given, not a static.
    tester.widget<AppScope>(find.byType(AppScope)).expiry!.announce();
    await tester.pumpAndSettle();

    expect(find.text('شاشة داخلية'), findsNothing, reason: 'the screen above is closed');
    expect(find.byType(SignInScreen), findsOneWidget);
  });
}
