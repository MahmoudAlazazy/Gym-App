import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/memberships/data/memberships_repository.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_plan.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_subscription.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/membership_plans_screen.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/memberships_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';

/// The two membership screens open with no controller handed to them.
///
/// That is the real path: the profile entry and the dashboard shortcut push the
/// screen bare and it finds its own cubit in the scope. Both looked the scope up
/// in `initState`, where an inherited widget is not available yet, so the test
/// that draws them always passed a controller and never took the path a coach
/// takes.
/// The tiers a live scope would hand the screen.
class _Tiers implements MembershipsRepository {
  int loads = 0;

  @override
  Future<List<CoachPlan>> plans() async {
    loads++;
    return const [
      CoachPlan(
        id: 'p-1',
        name: 'برو',
        priceCents: 49900,
        intervalMonths: 1,
      ),
    ];
  }

  @override
  Future<void> savePlan(CoachPlanDraft draft) async {}

  @override
  Future<void> retirePlan(String id) async {}

  @override
  Future<List<CoachSubscription>> subscriptions() async => const [];

  @override
  Future<CoachEarnings> earnings() async => const CoachEarnings();
}

void main() {
  freezeClock();

  Future<void> pump(WidgetTester tester, Widget screen) async {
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
        home: screen,
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('the tiers screen opens without a controller', (tester) async {
    await pump(tester, const MembershipPlansScreen());
    expect(tester.takeException(), isNull);
  });

  testWidgets('the memberships screen opens without a controller', (tester) async {
    await pump(tester, const MembershipsScreen());
    expect(tester.takeException(), isNull);
  });

  testWidgets('the tiers screen loads the tiers the scope holds', (tester) async {
    final tiers = _Tiers();
    final backend = DemoBackend(instant: true);
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppScope(
      coach: backend,
      application: backend,
      clients: backend,
      programs: backend,
      sessions: backend,
      assignments: backend,
      meals: backend,
      barcode: backend,
      chat: backend,
      memberships: tiers,
      demo: true,
      child: const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MembershipPlansScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tiers.loads, 1, reason: 'the screen reads its tiers through the scope');
    expect(tester.takeException(), isNull);
  });
}
