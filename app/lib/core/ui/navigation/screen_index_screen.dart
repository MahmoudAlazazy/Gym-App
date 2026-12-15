import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'app_routes.dart';

/// Every screen in the app, grouped by feature, each one opening its real
/// route.
///
/// This is the guarantee that nothing is orphaned: a screen the live flow does
/// not reach yet is still one tap away. It is reached from the profile area and
/// is the only place in the app that lists screens rather than showing them.
class ScreenIndexScreen extends StatelessWidget {
  const ScreenIndexScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sections = <(String, List<(String, String)>)>[
      (l.navSectionStart, [
        (l.navSplash, AppRoutes.splash),
        (l.navOnboarding, AppRoutes.onboarding),
        (l.navAccountType, AppRoutes.auth),
        (l.navSignIn, AppRoutes.signIn),
        (l.navRegister, AppRoutes.register),
        (l.navResetPassword, AppRoutes.resetPassword),
        (l.navVerifyEmail, AppRoutes.verifyEmail),
        (l.navJourneyIntro, AppRoutes.journeyIntro),
        (l.navQuestionnaire, AppRoutes.questionnaire),
        (l.navRegistrationSuccess, AppRoutes.registrationSuccess),
      ]),
      (l.navSectionCoaches, [
        (l.navCoaches, AppRoutes.coaches),
        (l.navCoachProfile, AppRoutes.coachProfile),
        (l.navMembershipCheckout, AppRoutes.membershipCheckout),
        (l.navCheckoutAlternate, AppRoutes.checkout),
        (l.navMemberships, AppRoutes.memberships),
      ]),
      (l.navSectionWorkouts, [
        (l.navHome, AppRoutes.home),
        (l.navWorkoutHome, AppRoutes.workoutHome),
        (l.navWorkoutDetail, AppRoutes.workoutDetail),
        (l.navActiveSession, AppRoutes.session),
        (l.navSessionLog, AppRoutes.sessionLog),
        (l.navWorkoutBrowseScreen, AppRoutes.exerciseBrowse),
        (l.navExerciseDetail, AppRoutes.exerciseDetail),
        (l.navMuscleMapScreen, AppRoutes.muscleMap),
        (l.navExercisePicker, AppRoutes.exercisePicker),
        (l.navPushDay, AppRoutes.pushDay),
        (l.navWorkoutPlanScreen, AppRoutes.workoutPlan),
      ]),
      (l.navSectionPlan, [
        (l.navYourPlan, AppRoutes.yourPlan),
        (l.navClientPlanScreen, AppRoutes.clientPlan),
        (l.navProgramme, AppRoutes.programme),
        (l.navProgramWeekScreen, AppRoutes.programWeek),
      ]),
      (l.navSectionYou, [
        (l.navMeals, AppRoutes.mealLog),
        (l.navMealCheckIn, AppRoutes.mealCheckIn),
        (l.navProgress, AppRoutes.progress),
        (l.navChat, AppRoutes.chat),
        (l.navProfile, AppRoutes.profile),
        (l.navFormCheck, AppRoutes.formCheck),
        (l.navNotifications, AppRoutes.notifications),
        (l.navCreditsScreen, AppRoutes.credits),
      ]),
      (l.navSectionTools, [
        (l.navTargets, AppRoutes.targets),
        (l.navProgramWeekScreen, AppRoutes.programWeek),
        (l.navWorkoutBuilder, AppRoutes.workoutBuilder),
      ]),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(l.navAllScreens, style: AppTypography.title.copyWith(fontSize: 18)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          for (final section in sections) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
              child: Text(section.$1, style: AppTypography.sectionTitle),
            ),
            for (final row in section.$2)
              _IndexRow(title: row.$1, route: row.$2),
          ],
        ],
      ),
    );
  }
}

class _IndexRow extends StatelessWidget {
  const _IndexRow({required this.title, required this.route});

  final String title;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).pushNamed(route),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(title, style: AppTypography.title.copyWith(fontSize: 14.5)),
              ),
              const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDim),
            ],
          ),
        ),
      ),
    );
  }
}
