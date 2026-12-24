// The app's router.
//
// Every screen keeps the name it already had: the routes are built from the same
// table the app used before, so a path is spelled once in route_paths.dart and a
// screen is still reached by that name. What changed is who owns navigation:
// GoRouter owns the stack, the redirect guards a screen opened without a
// session, and the splash hands over with `go` instead of a named push.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../di/service_locator.dart';
import '../../session/session_decision_store.dart';
import '../../session/session_gate.dart';
import '../../session/session_holder.dart';
import '../../../features/onboarding/presentation/screens/splash_screen.dart';
import 'app_routes.dart';
import 'nav_support.dart' show routeForDecision;
import 'route_error_screen.dart';
import 'route_paths.dart' as paths;

/// The screens anyone may open without a session. Everything else is behind the
/// gate: the app opens on the splash, and a signed-out session only ever reaches
/// these.
const Set<String> publicRoutes = {
  paths.splash,
  paths.onboarding,
  paths.journeyIntro,
  paths.signIn,
  paths.register,
  paths.auth,
  paths.questionnaire,
  paths.registrationSuccess,
  paths.verifyEmail,
  paths.resetPassword,
  paths.terms,
  paths.privacy,
  paths.licenses,
  paths.support,
  paths.unreachable,
  paths.unexpected,
};

/// Builds the one router the app runs on.
///
/// [decisions] is filled by the splash as it opens, so the guard answers from a
/// decision that was already made instead of reading the session again on every
/// navigation.
/// [gate] is what the splash asks; the app passes nothing and the service
/// locator's gate is used, a test passes its own answer.
/// [initialLocation] opens straight on a screen, for a deep link or a capture.
GoRouter createAppRouter({
  required SessionDecisionStore decisions,
  SessionGate? gate,
  String initialLocation = paths.splash,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    // The same error screen a name that is not in the table landed on before.
    errorBuilder: (context, state) =>
        RouteErrorScreen(route: state.uri.toString()),
    redirect: (context, state) {
      final path = state.uri.path;
      if (publicRoutes.contains(path)) return null;
      final decision = decisions.value;
      // Nothing decided yet: the splash is still on screen and will hand over
      // with the answer. Nothing to guard.
      if (decision == null) return null;
      // The splash's answer is about the launch, not about now. A person who
      // signed in after it (or confirmed his address, or reset his password)
      // has a session, and the walkthrough he is being sent to is the screen he
      // has just left: the guard would put a signed-in account back outside the
      // app it just opened. Only a session-less visitor is turned away.
      final signedIn = SessionHolder.instance.isSignedIn;
      if (decision.destination == SessionDestination.onboarding) {
        if (!signedIn) return routeForDecision(decision);
        return null;
      }
      // The decision said there was a session. A session that has ended since -
      // a refresh that failed, a sign-out, a token that was cleared - must not
      // leave the screens behind the guard reachable on the strength of an
      // answer that is no longer true.
      if (!signedIn) return paths.signIn;
      return null;
    },
    routes: [
      GoRoute(
        path: paths.splash,
        pageBuilder: (context, state) => MaterialPage<void>(
          key: state.pageKey,
          name: paths.splash,
          child: SplashScreen(gate: gate ?? ServiceLocator.sessionGate),
        ),
      ),
      ...appRouteEntries(),
    ],
  );
}

/// Every screen route, built from the one table in [AppRoutes].
///
/// The screen is built inside the page it belongs to, so a builder that reads
/// `ModalRoute.of(context).settings.arguments` reads its own route's arguments.
/// Built with the router's context instead, it would read the arguments of the
/// route underneath: the exercise page opened from the library would find no
/// exercise, and a session would open with no assignment.
List<RouteBase> appRouteEntries() => [
      for (final entry in AppRoutes.map.entries)
        if (entry.key != paths.splash)
          GoRoute(
            path: entry.key,
            pageBuilder: (context, state) => MaterialPage<void>(
              // The name and the arguments travel with the page, so a screen
              // that reads ModalRoute.of(context).settings keeps working.
              key: state.pageKey,
              name: entry.key,
              arguments: state.extra,
              child: Builder(builder: entry.value),
            ),
          ),
    ];
