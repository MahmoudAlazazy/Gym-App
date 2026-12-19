// The router's guard reads one decision, recorded by the splash when the app
// opens. A sign-in changes that decision mid-launch, so whoever signs in has to
// record the new one - otherwise the guard keeps the launch answer and sends a
// signed-in person back to the walkthrough.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gym_app/core/session/session_decision_store.dart';
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/core/ui/navigation/app_router.dart';
import 'package:gym_app/core/ui/navigation/nav_support.dart';
import 'package:gym_app/core/ui/navigation/route_paths.dart' as route_paths;
import 'package:gym_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

Future<void> _pump(WidgetTester tester, SessionDecisionStore store,
    GoRouter router) async {
  await tester.pumpWidget(SessionScope(
    store: store,
    child: MaterialApp.router(
      routerConfig: router,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    ),
  ));
  await tester.pump();
}

void main() {
  testWidgets('a decision recorded after launch is what the guard reads',
      (tester) async {
    final store = SessionDecisionStore()
      ..record(const SessionDecision(SessionDestination.onboarding));
    final router =
        createAppRouter(decisions: store, initialLocation: route_paths.onboarding);
    await _pump(tester, store, router);

    // The trap: the guard still holds the launch answer, so the signed-in
    // screen is sent back to the walkthrough.
    router.go(route_paths.home);
    expect(router.state.uri.path, route_paths.onboarding,
        reason: 'the guard answers from the recorded decision');

    // The fix: the session change is recorded before the screen moves.
    final context = tester.element(find.byType(OnboardingScreen));
    recordSession(
        context, const SessionDecision(SessionDestination.clientStart));
    expect(store.value?.destination, SessionDestination.clientStart);
    expect(routeForDecision(store.value!), route_paths.home);

    router.go(route_paths.home);
    expect(router.state.uri.path, route_paths.home,
        reason: 'a recorded sign-in lets the signed-in screen through');
  });

  testWidgets('a sign-out puts the walkthrough back', (tester) async {
    final store = SessionDecisionStore()
      ..record(const SessionDecision(SessionDestination.clientStart));
    final router =
        createAppRouter(decisions: store, initialLocation: route_paths.onboarding);
    await _pump(tester, store, router);

    final context = tester.element(find.byType(OnboardingScreen));
    afterSignOut(context);
    expect(store.value?.destination, SessionDestination.onboarding);
    expect(router.state.uri.path, route_paths.onboarding);
  });
}
