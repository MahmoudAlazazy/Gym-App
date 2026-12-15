import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'app_routes.dart';

/// Every screen in the app, grouped by feature, each one opening its real
/// route.
///
/// This is the guarantee that nothing is orphaned: a screen that the live flow
/// does not reach yet is still one tap away, with the fixture arguments its
/// route needs. It is reached from the profile area, and it is the only place
/// in the app that lists screens rather than showing them.
class ScreenIndexScreen extends StatelessWidget {
  const ScreenIndexScreen({super.key});

  static const _sections = <(String, List<(String, String, String)>)>[
    ('Onboarding and auth', [
      ('Splash', 'Launch screen, then the gate decides', AppRoutes.splash),
      ('Onboarding', 'Three intro slides', AppRoutes.onboarding),
      ('Account type', 'Client or coach, before signing up', AppRoutes.auth),
      ('Sign in', 'Email and password', AppRoutes.signIn),
      ('Register', 'Create an account', AppRoutes.register),
      ('Reset password', 'Forgotten password', AppRoutes.resetPassword),
      ('Verify email', 'Code sent to the address', AppRoutes.verifyEmail),
      ('Journey intro', 'The intro before the questionnaire', AppRoutes.journeyIntro),
      ('Questionnaire', 'Goal, days, place, injuries', AppRoutes.questionnaire),
      ('Registration success', 'Account and programme ready', AppRoutes.registrationSuccess),
    ]),
    ('Coaches and memberships', [
      ('Coaches', 'The directory, search and chips', AppRoutes.coaches),
      ('Coach profile', 'One coach, his plans and reviews', AppRoutes.coachProfile),
      ('Membership checkout', 'Chosen plan, receipt, submit', AppRoutes.membershipCheckout),
      ('Checkout (alternate)', 'The earlier checkout screen', AppRoutes.checkout),
      ('Memberships', 'Current membership and offers', AppRoutes.memberships),
    ]),
    ('Home and workouts', [
      ('Home', 'Coach card, today, weekly ring', AppRoutes.home),
      ('Workout home', 'The workout home screen', AppRoutes.workoutHome),
      ('Workout detail', 'One assigned session', AppRoutes.workoutDetail),
      ('Active session', 'Logging the session', AppRoutes.session),
      ('Session log', 'The per-exercise log', AppRoutes.sessionLog),
      ('Workout browse', 'The exercise catalogue', AppRoutes.exerciseBrowse),
      ('Exercise detail', 'One exercise', AppRoutes.exerciseDetail),
      ('Muscle map', 'Which muscles an exercise trains', AppRoutes.muscleMap),
      ('Exercise picker', 'Pick exercises for a workout', AppRoutes.exercisePicker),
      ('Push day', 'A single-day workout', AppRoutes.pushDay),
      ('Workout plan', 'The week plan screen', AppRoutes.workoutPlan),
    ]),
    ('Plan', [
      ('Your plan', 'The Plans tab', AppRoutes.yourPlan),
      ('Client plan', 'The coach-set plan, read only', AppRoutes.clientPlan),
      ('Programme', 'The full programme', AppRoutes.programme),
      ('Program week', 'The week of a programme', AppRoutes.programWeek),
    ]),
    ('Meals, progress and profile', [
      ('Meals', 'The day of meals', AppRoutes.mealLog),
      ('Meal check-in', 'Send a meal to the coach', AppRoutes.mealCheckIn),
      ('Progress', 'Logged sessions and streak', AppRoutes.progress),
      ('Chat', 'The conversation with the coach', AppRoutes.chat),
      ('Profile', 'Photo, name, targets', AppRoutes.profile),
      ('Form check', 'Video form check', AppRoutes.formCheck),
      ('Notifications', 'Decisions and reminders', AppRoutes.notifications),
      ('Credits', 'Licences and attribution', AppRoutes.credits),
    ]),
    ('Coach tools', [
      ('Targets', 'Targets for one client', AppRoutes.targets),
      ('Program week', 'Assemble a week', AppRoutes.programWeek),
      ('Workout builder', 'Edit a workout', AppRoutes.workoutBuilder),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text('All screens',
            style: AppTypography.title.copyWith(fontSize: 18)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          for (final section in _sections) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
              child: Text(section.$1, style: AppTypography.sectionTitle),
            ),
            for (final row in section.$2)
              _IndexRow(title: row.$1, subtitle: row.$2, route: row.$3),
          ],
        ],
      ),
    );
  }
}

class _IndexRow extends StatelessWidget {
  const _IndexRow({required this.title, required this.subtitle, required this.route});

  final String title;
  final String subtitle;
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: AppTypography.title.copyWith(fontSize: 14.5)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: AppTypography.subtitle
                            .copyWith(fontSize: 11.5, color: AppColors.textDim)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textDim),
            ],
          ),
        ),
      ),
    );
  }
}
