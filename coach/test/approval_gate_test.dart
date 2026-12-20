import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/session/coach_gate.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/domain/coach_application_state.dart';
import 'package:fit_club_coach/features/auth/domain/coach_profile.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/frozen_clock.dart';

/// A coach has to be approved before he can work. These tests pin what the app
/// does with each state of `public.coach_applications`: the waiting screen, and
/// that nothing of the working app is behind it.
class _Backend extends DemoBackend {
  _Backend(this.profile) : super(instant: true);

  final CoachProfile profile;

  @override
  Future<CoachProfile?> loadSignedIn() async => profile;

  @override
  Future<CoachProfile> signIn({required String email, required String password}) async =>
      profile;
}

CoachProfile _profile(CoachApplicationStatus? status) => CoachProfile(
      id: 'acct-1',
      role: 'client',
      fullName: 'محمود محمد',
      application: status == null
          ? null
          : CoachApplicationState(
              status: status,
              submittedAt: DateTime(2026, 12, 10),
              reviewNote: status == CoachApplicationStatus.rejected
                  ? 'الشهادة مش واضحة'
                  : null,
            ),
    );

Widget _app(CoachProfile profile, Locale locale) => AppScope.demo(
      backend: _Backend(profile),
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

  Future<void> pump(WidgetTester tester, CoachProfile profile, Locale locale) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(profile, locale));
    await tester.pumpAndSettle();
  }

  testWidgets('a pending coach is told he is waiting, in the approved Arabic wording',
      (tester) async {
    await pump(tester, _profile(CoachApplicationStatus.pending), const Locale('ar'));

    expect(find.text('حسابك في انتظار موافقة الأدمن'), findsOneWidget);
    // the real status off his own row, not a made-up one
    expect(find.text('قيد المراجعة'), findsOneWidget);
    // and no working app behind it
    expect(find.text('مفيش عملاء'), findsNothing);
    expect(find.text('اتأكد تاني'), findsOneWidget);
  });

  testWidgets('the same coach in English gets the English line', (tester) async {
    await pump(tester, _profile(CoachApplicationStatus.pending), const Locale('en'));

    expect(find.text('Your account is waiting for admin approval.'), findsOneWidget);
    expect(find.text('Pending review'), findsOneWidget);
    expect(find.text('Check again'), findsOneWidget);
  });

  testWidgets('a rejected coach sees the reviewer note', (tester) async {
    await pump(tester, _profile(CoachApplicationStatus.rejected), const Locale('ar'));

    // his note is quoted and labelled as his, not written as our own line
    expect(find.textContaining('الشهادة مش واضحة'), findsOneWidget);
    expect(find.text('ملاحظة الأدمن'), findsOneWidget);
    expect(find.text('مرفوض'), findsOneWidget);
    // and no button that would read the same rejected row forever
    expect(find.text('اتأكد تاني'), findsNothing);
    expect(find.textContaining('كلّم الأدمن'), findsOneWidget);
  });

  testWidgets('an account with no application is still told it is not a coach account',
      (tester) async {
    await pump(tester, _profile(null), const Locale('ar'));

    expect(find.text('الحساب ده مش حساب كوتش'), findsOneWidget);
    expect(find.text('حسابك في انتظار موافقة الأدمن'), findsNothing);
  });

  testWidgets('an approved coach lands on the working app', (tester) async {
    await pump(
        tester,
        const CoachProfile(id: 'acct-1', role: 'coach', fullName: 'أحمد شوقي'),
        const Locale('ar'));

    expect(find.text('حسابك في انتظار موافقة الأدمن'), findsNothing);
    // The dashboard's header is the greeting with his name, and the numbers
    // sit under it; "لوحتك" was the old page title and is not on the screen.
    expect(find.text('إجمالي العملاء'), findsOneWidget);
  });

  testWidgets('signing in as a pending coach is not a failed sign-in', (tester) async {
    final backend = _Backend(_profile(CoachApplicationStatus.pending));
    final session = SessionCubit(backend);
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope.demo(
      backend: backend,
      child: MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: SignInScreen(session: session),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'coach@fit.club');
    await tester.enterText(find.byType(TextField).last, 'secret123');
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();

    expect(find.text('Sign-in failed. Check the email and the password.'), findsNothing);
    expect(session.stage, SessionStage.notApproved);
  });
}
