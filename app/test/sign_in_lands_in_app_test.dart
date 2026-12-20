import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app/core/session/session_decision_store.dart';
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/core/session/session_holder.dart';
import 'package:gym_app/core/ui/navigation/app_router.dart';
import 'package:gym_app/core/ui/navigation/nav_support.dart' show afterSignIn;
import 'package:gym_app/core/ui/navigation/route_paths.dart' as paths;
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// Where a sign-in lands.
///
/// The splash decides where the app opens and the router keeps that answer. A
/// person who signs in later is not the visitor the splash met: the fresh answer
/// has to reach the router, or the guard sends him back to the walkthrough he
/// has just left. The reverse rule is pinned too, because it is his own: a
/// signed-out visitor lands on the walkthrough and then on the login screen.

class _Gate implements SessionGate {
  const _Gate(this.destination);

  final SessionDestination destination;

  @override
  Future<SessionDecision> decide() async => SessionDecision(destination);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  required SessionDecisionStore decisions,
  required String initialLocation,
}) async {
  tester.view.physicalSize = const Size(720, 1600);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  final router = createAppRouter(
    decisions: decisions,
    gate: const _Gate(SessionDestination.onboarding),
    initialLocation: initialLocation,
  );
  await tester.pumpWidget(SessionScope(
    store: decisions,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    ),
  ));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  setUp(() {
    SessionHolder.instance.signedOut();
    // The sign-in route asks the locator for its controller. Without a backend
    // in a test it is the demo one, which renders the same screen.
    if (!GetIt.instance.isRegistered<AuthCubit>()) {
      GetIt.instance.registerFactory<AuthCubit>(() => AuthCubit());
    }
  });

  testWidgets('a sign-in lands in the app, not back on the walkthrough',
      (tester) async {
    // The splash met a visitor, so the answer it recorded is the walkthrough.
    final decisions = SessionDecisionStore()
      ..record(const SessionDecision(SessionDestination.onboarding));
    final router = await _pumpApp(tester, decisions: decisions, initialLocation: paths.signIn);
    expect(find.byType(SignInScreen), findsOneWidget);

    // He signs in: the tokens are stored and the account is known.
    SessionHolder.instance.signedIn('user-1');
    await afterSignIn(
      tester.element(find.byType(SignInScreen)),
      gate: const _Gate(SessionDestination.clientStart),
    );
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, paths.home);
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  testWidgets('a signed-out visitor still lands on the walkthrough',
      (tester) async {
    final decisions = SessionDecisionStore()
      ..record(const SessionDecision(SessionDestination.onboarding));
    final router =
        await _pumpApp(tester, decisions: decisions, initialLocation: paths.home);
    await tester.pumpAndSettle();

    expect(router.routerDelegate.currentConfiguration.uri.path, paths.onboarding);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}
