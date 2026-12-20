import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:fit_club_coach/features/form_checks/data/form_checks_repository.dart';
import 'package:fit_club_coach/features/form_checks/domain/form_check.dart';
import 'package:fit_club_coach/features/form_checks/presentation/form_checks_cubit.dart';
import 'package:fit_club_coach/features/form_checks/presentation/screens/form_checks_screen.dart';
import 'package:fit_club_coach/features/memberships/data/memberships_repository.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_plan.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_subscription.dart';
import 'package:fit_club_coach/features/memberships/presentation/memberships_cubit.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/membership_plans_screen.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/memberships_screen.dart';
import 'package:fit_club_coach/features/nutrition/nutrition_plan_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';

/// The screens no picture in the suite had drawn yet.
///
/// A `RenderFlex` overflow throws in a widget test, so a screen that is only
/// ever seen on a phone nobody renders is a screen whose layout has never been
/// checked. Each case below draws one of them at a narrow phone's width and
/// fails if anything overflows.

final DateTime _now = DateTime(2026, 12, 14, 18, 30);

Widget _app(Widget screen) => AppScope.demo(
      backend: DemoBackend(instant: true, at: _now),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: screen,
      ),
    );

/// The tiers a coach sells, and the subscriptions against them.
class _Memberships implements MembershipsRepository {
  @override
  Future<List<CoachPlan>> plans() async => const [];

  @override
  Future<void> savePlan(CoachPlanDraft draft) async {}

  @override
  Future<void> retirePlan(String id) async {}

  @override
  Future<List<CoachSubscription>> subscriptions() async => const [];

  @override
  Future<CoachEarnings> earnings() async => const CoachEarnings();
}

/// No clips: the screen's empty state is what this draws.
class _NoClips implements FormChecksRepository {
  @override
  Future<List<FormCheck>> load() async => const [];

  @override
  Future<void> markWatched(String id) async {}

  @override
  Future<void> reply({required String id, required String body}) async {}
}

void main() {
  freezeClock();

  Future<void> shoot(WidgetTester tester, Widget screen, {bool settle = true}) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(screen));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      // A screen that is still loading never settles: a spinner is an endless
      // animation. Two frames are enough to lay it out, which is what this is
      // checking.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('memberships', (tester) async {
    final cubit = MembershipsCubit(_Memberships());
    await cubit.loadMemberships();
    await shoot(tester, MembershipsScreen(controller: cubit));
    await cubit.close();
  });

  testWidgets('plans', (tester) async {
    final cubit = MembershipsCubit(_Memberships());
    await cubit.loadPlans();
    await shoot(tester, MembershipPlansScreen(controller: cubit));
    await cubit.close();
  });

  testWidgets('form checks', (tester) async {
    final cubit = FormChecksCubit(_NoClips());
    await cubit.load();
    await shoot(tester, FormChecksScreen(controller: cubit));
    await cubit.close();
  });

  testWidgets('nutrition plan', (tester) async {
    await shoot(tester,
        const NutritionPlanScreen(clientId: 'c1', clientName: 'أحمد سيد'),
        settle: false);
  });

  testWidgets('coach registration, first step', (tester) async {
    await shoot(tester, const CoachRegistrationScreen());
  });
}
