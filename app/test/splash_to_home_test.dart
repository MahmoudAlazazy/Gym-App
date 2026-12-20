import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/session/session_decision_store.dart';
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/core/ui/navigation/app_router.dart';
import 'package:gym_app/core/ui/navigation/route_paths.dart' as paths;
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:get_it/get_it.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';
import 'package:gym_app/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// Where the app opens, for each session state, through the router.
///
/// The splash decides and the router carries the answer: these pin the screen
/// that opens for a visitor, a signed-in client, an unconfirmed email, and the
/// link in the confirmation mail, so a router change cannot move any of them.

class _Gate implements SessionGate {
  const _Gate(this.destination);

  final SessionDestination destination;

  @override
  Future<SessionDecision> decide() async => SessionDecision(destination);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required SessionDecisionStore decisions,
  SessionGate? gate,
  String initialLocation = paths.splash,
}) async {
  tester.view.physicalSize = const Size(720, 1600);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    routerConfig: createAppRouter(
      decisions: decisions,
      gate: gate,
      initialLocation: initialLocation,
    ),
  ));
}

/// The splash holds for its own beat and decodes real artwork: let the async
/// work happen, then carry the clock past the hold.
Future<void> _pastTheSplash(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pump();
  await tester.pump(SplashScreen.minimumHold + const Duration(milliseconds: 100));
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    // The questionnaire and the confirmation screens ask the locator for their
    // controller. Without a backend in a test it is the demo one, which renders
    // the same screen.
    if (!GetIt.instance.isRegistered<AuthCubit>()) {
      GetIt.instance.registerFactory<AuthCubit>(() => AuthCubit());
    }
  });

  testWidgets('a visitor lands on the walkthrough', (tester) async {
    await _pumpApp(
      tester,
      decisions: SessionDecisionStore(),
      gate: const _Gate(SessionDestination.onboarding),
    );
    await _pastTheSplash(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('a signed-in client lands on home', (tester) async {
    await _pumpApp(
      tester,
      decisions: SessionDecisionStore(),
      gate: const _Gate(SessionDestination.clientStart),
    );
    await _pastTheSplash(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a client with no answers yet lands on the questionnaire',
      (tester) async {
    await _pumpApp(
      tester,
      decisions: SessionDecisionStore(),
      gate: const _Gate(SessionDestination.clientQuestionnaire),
    );
    await _pastTheSplash(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  testWidgets('the confirmation link opens the verify screen', (tester) async {
    // What the app does when the mail's link is the first thing it sees: the
    // route is public, so no session is needed to land on it.
    await _pumpApp(
      tester,
      decisions: SessionDecisionStore(),
      initialLocation: paths.verifyEmail,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
  });

  testWidgets('a signed-out session cannot open a screen behind the gate',
      (tester) async {
    final decisions = SessionDecisionStore()
      ..record(const SessionDecision(SessionDestination.onboarding));
    await _pumpApp(
      tester,
      decisions: decisions,
      initialLocation: paths.home,
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}
