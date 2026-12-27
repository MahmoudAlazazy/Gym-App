import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/core/session/coach_gate.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/domain/coach_profile.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/frozen_clock.dart';

/// The one screen in the app nothing had drawn.
///
/// A coach whose server did not answer keeps his token: the gate must show the
/// "could not reach the server" screen and not sign-in, and its retry must read
/// the session again and open the app. `session_restore_test` pins the cubit's
/// stage; this draws the screen the coach actually sees, at a narrow phone's
/// width, where an overflow fails the test.
class _Backend extends DemoBackend {
  _Backend() : super(instant: true);

  /// How many times the session was read. One failed read is a coach who opens
  /// the app on a dead connection; the second is his retry.
  int reads = 0;

  @override
  Future<CoachProfile?> loadSignedIn() async {
    reads++;
    if (reads == 1) {
      throw const AppException('slow', code: 'timeout');
    }
    return const CoachProfile(id: 'acct-1', role: 'coach', fullName: 'أحمد شوقي');
  }
}

Widget _app(_Backend backend, Locale locale) => AppScope.demo(
      backend: backend,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const CoachGate(),
      ),
    );

void main() {
  freezeClock();
  setUp(() => SharedPreferences.setMockInitialValues({'coach_walkthrough_seen': true}));

  Future<void> pump(WidgetTester tester, _Backend backend, Locale locale) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(backend, locale));
    await tester.pumpAndSettle();
  }

  testWidgets('a server that did not answer is not a signed-out coach',
      (tester) async {
    await pump(tester, _Backend(), const Locale('ar'));

    expect(find.text('مش قادرين نوصل للسيرفر'), findsOneWidget);
    // `ScriptText` wraps each full stop in a directional isolate so an Arabic
    // sentence keeps its period on the left, so the drawn string is not
    // character-for-character the l10n one; the two clauses match as they are.
    expect(find.textContaining('جلستك زي ما هي'), findsOneWidget);
    expect(find.textContaining('اتأكد من النت وجرّب تاني'), findsOneWidget);
    // The token is still on the device, so this must not be sign-in.
    expect(find.byType(SignInScreen), findsNothing);
    // and nothing of the working app is behind it
    expect(find.text('إجمالي العملاء'), findsNothing);
  });

  testWidgets('the same coach in English gets the English line', (tester) async {
    await pump(tester, _Backend(), const Locale('en'));

    expect(find.text('Could not reach the server'), findsOneWidget);
    expect(
        find.text('Your session is still here. Check your connection and try again.'),
        findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('the retry reads the session again and opens the app', (tester) async {
    final backend = _Backend();
    await pump(tester, backend, const Locale('ar'));
    expect(backend.reads, 1);

    await tester.tap(find.text('جرّب تاني'));
    await tester.pumpAndSettle();

    expect(backend.reads, 2);
    // The screen is gone and the dashboard is what he sees now.
    expect(find.text('مش قادرين نوصل للسيرفر'), findsNothing);
    expect(find.text('إجمالي العملاء'), findsOneWidget);
  });
}
