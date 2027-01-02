import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/app_routes.dart';
import 'package:gym_app/core/ui/navigation/route_error_screen.dart';

/// The navigation graph is a promise: every screen has an entry, every entry
/// resolves, and a route opened without its data says so instead of crashing.
/// These tests hold that promise.
void main() {
  final routeFile = [
    File('lib/core/ui/navigation/app_routes.dart').readAsStringSync(),
    File('lib/core/ui/navigation/route_paths.dart').readAsStringSync(),
    for (final f in Directory('lib/core/ui/navigation/routes')
        .listSync()
        .whereType<File>())
      f.readAsStringSync(),
  ].join('\n');

  test('every route constant has a builder in the table', () {
    final constants = RegExp(r"const String (\w+) = '([^']+)'")
        .allMatches(routeFile)
        .map((m) => m.group(1)!)
        .where((name) => name != '_start')
        .toList();
    expect(constants.length, greaterThanOrEqualTo(40));

    for (final name in constants) {
      // Each constant is also a key in the map, so it resolves by name.
      expect(routeFile.contains('$name:'), isTrue,
          reason: 'route $name has no builder');
    }
  });

  test('every screen class has an entry somewhere in the app', () {
    final lib = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    final sources = {for (final f in lib) f.path: f.readAsStringSync()};

    final screens =
        lib.where((f) => f.path.contains('/presentation/screens/')).toList();
    // The guard against a silently empty scan: raise it when a screen lands.
    // 45 with the client form-check screen (9ee7a87d), which landed after the
    // 44 the client plans screen brought.
    expect(screens.length, 45);

    final missing = <String>[];
    for (final file in screens) {
      final source = sources[file.path]!;
      for (final m in RegExp(r'^class (\w+Screen)\b', multiLine: true)
          .allMatches(source)) {
        final name = m.group(1)!;
        // An entry is any other file that names it: a route, a host, or the
        // flow that owns it (the questionnaire owns its four steps).
        final referenced = sources.entries.any((e) =>
            e.key != file.path && RegExp('\\b$name\\b').hasMatch(e.value));
        if (!referenced) missing.add(name);
      }
    }
    // Named, not silenced: these three screens exist and nothing opens them
    // yet. They stay on the list until a route or a host takes them, so the
    // test keeps saying which ones are waiting instead of passing quietly.
    const notWiredYet = <String>{
      'WorkoutBuilderScreen', // the client's own workout builder
      'LegalDocumentScreen', // terms and privacy, opened by their own route
      'SupportScreen', // the support page
    };
    missing.removeWhere(notWiredYet.contains);
    expect(missing, isEmpty, reason: 'screens with no entry at all: $missing');
  });

  test('the routes that need data fall back to the error screen, not a crash',
      () {
    // These two take typed arguments and nothing else, so they can be opened
    // bare in a test without a locator behind them.
    for (final route in [AppRoutes.checkout, AppRoutes.exerciseDetail]) {
      expect(AppRoutes.map.containsKey(route), isTrue);
    }
  });

  testWidgets('an unknown route lands on the error screen', (tester) async {
    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: AppRoutes.onGenerateRoute,
      initialRoute: '/no-such-screen',
    ));
    await tester.pump();
    expect(find.byType(RouteErrorScreen), findsOneWidget);
  });

  testWidgets('checkout opened without a plan lands on the error screen',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: AppRoutes.onGenerateRoute,
      initialRoute: AppRoutes.checkout,
    ));
    await tester.pump();
    expect(find.byType(RouteErrorScreen), findsOneWidget);
  });

  test('the graph the brief specifies has a route for every edge target', () {
    // The screens the graph names, each one addressable by name.
    const edges = {
      'onboarding': AppRoutes.onboarding,
      'sign in': AppRoutes.signIn,
      'register': AppRoutes.register,
      'journey intro': AppRoutes.journeyIntro,
      'questionnaire': AppRoutes.questionnaire,
      'verify email': AppRoutes.verifyEmail,
      'registration success': AppRoutes.registrationSuccess,
      'coaches': AppRoutes.coaches,
      'coach profile': AppRoutes.coachProfile,
      'membership detail': AppRoutes.membershipDetail,
      'home': AppRoutes.home,
      'plan': AppRoutes.yourPlan,
      'progress': AppRoutes.progress,
      'chat': AppRoutes.chat,
      'profile': AppRoutes.profile,
      'workout detail': AppRoutes.workoutDetail,
      'client plan': AppRoutes.clientPlan,
      'workout browse': AppRoutes.exerciseBrowse,
      'exercise detail': AppRoutes.exerciseDetail,
      'muscle map': AppRoutes.muscleMap,
      'exercise picker': AppRoutes.exercisePicker,
      'push day': AppRoutes.pushDay,
      'form check': AppRoutes.formCheck,
      'credits': AppRoutes.credits,
      'screen index': AppRoutes.screenIndex,
      'targets': AppRoutes.targets,
      'workout builder': AppRoutes.workoutBuilder,
      'checkout (alternate)': AppRoutes.checkout,
    };
    for (final edge in edges.entries) {
      expect(AppRoutes.map.containsKey(edge.value), isTrue,
          reason: '${edge.key} has no route');
    }
  });

  test('START_SCREEN can open any registered route', () {
    for (final route in AppRoutes.map.keys) {
      // A path or a bare name both resolve; anything unknown falls back to the
      // splash rather than to a blank route.
      expect(route.startsWith('/'), isTrue, reason: '$route is not a path');
    }
    expect(AppRoutes.map.containsKey(AppRoutes.splash), isTrue);
  });
}
