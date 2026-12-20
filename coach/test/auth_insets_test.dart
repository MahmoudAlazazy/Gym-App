import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/not_a_coach_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/account_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/become_coach_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/frozen_clock.dart';

/// The status bar and the home indicator are the system's, not ours: no auth
/// screen may draw a control under them. A real phone reports a 47pt status bar
/// and a 34pt home indicator; these tests put exactly those insets on the screen
/// and check where the top and bottom controls actually land.
const _topInset = 47.0;
const _bottomInset = 34.0;

Widget _app(Widget screen, {Locale locale = const Locale('en')}) => AppScope.demo(
      backend: DemoBackend(instant: true),
      child: MaterialApp(
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: _topInset, bottom: _bottomInset),
            viewPadding: const EdgeInsets.only(top: _topInset, bottom: _bottomInset),
          ),
          child: child!,
        ),
        home: screen,
      ),
    );

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(screen));
  await tester.pumpAndSettle();
}

/// Nothing the screen draws may start above the status bar, and nothing that is
/// on screen may end under the home indicator. Content that scrolls is allowed
/// to continue below the fold: that is what scrolling is for.
bool _insideAScrollView(Element element) {
  var found = false;
  element.visitAncestorElements((ancestor) {
    if (ancestor.widget is Scrollable) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

void _expectClearOfSystemBars(WidgetTester tester) {
  for (final element in find.byType(Text).evaluate()) {
    final box = element.renderObject as RenderBox?;
    if (box == null || !box.hasSize) continue;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top > 728) continue; // below the fold
    expect(top, greaterThanOrEqualTo(_topInset),
        reason: 'a text is drawn under the status bar');
    if (_insideAScrollView(element)) continue;
    final bottom = top + box.size.height;
    expect(bottom, lessThanOrEqualTo(728 - _bottomInset + 0.5),
        reason: 'a text is drawn under the home indicator');
  }
}

void main() {
  freezeClock();
  testWidgets('sign-in keeps its header clear of the status bar', (tester) async {
    final session = SessionCubit(DemoBackend(instant: true));
    await _pump(tester, SignInScreen(session: session));
    _expectClearOfSystemBars(tester);
  });

  testWidgets('the account screen keeps its fields clear', (tester) async {
    await _pump(tester, AccountScreen(onContinue: (_, __) {}));
    _expectClearOfSystemBars(tester);
  });

  testWidgets('become a coach keeps its skip and its button clear', (tester) async {
    await _pump(tester, const BecomeCoachScreen());
    _expectClearOfSystemBars(tester);
  });

  testWidgets('every registration step keeps its header clear', (tester) async {
    for (final step in [0, 1, 2]) {
      await _pump(tester, CoachRegistrationScreen(initialStep: step));
      _expectClearOfSystemBars(tester);
    }
  });

  testWidgets('the not-a-coach screen keeps its copy clear', (tester) async {
    final session = SessionCubit(DemoBackend(instant: true));
    await _pump(tester, NotACoachScreen(session: session));
    _expectClearOfSystemBars(tester);
  });
}
