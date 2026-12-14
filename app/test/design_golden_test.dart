import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/services/document_picker.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/features/auth/domain/entities/account_type.dart';
import 'package:gym_app/features/auth/presentation/screens/auth_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/choose_account_type_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/presentation/screens/exercise_browse_screen.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:gym_app/features/coach_clients/domain/entities/coach_client.dart';
import 'package:gym_app/features/coach_clients/presentation/screens/client_detail_screen.dart';
import 'package:gym_app/features/coach_clients/presentation/screens/coach_clients_screen.dart';
import 'package:gym_app/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:gym_app/features/coach_onboarding/presentation/screens/become_coach_screen.dart';
import 'package:gym_app/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:gym_app/features/coach_onboarding/presentation/screens/coach_registration_success_screen.dart';
import 'package:gym_app/features/coach_onboarding/presentation/widgets/coach_decor.dart';
import 'package:gym_app/features/coach_onboarding/presentation/widgets/frosted_date_picker.dart';
import 'package:gym_app/features/coach_onboarding/presentation/widgets/frosted_overlay.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
import 'package:gym_app/features/form_check/presentation/screens/form_check_screen.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/meals/domain/entities/meal_entry.dart';
import 'package:gym_app/features/meals/domain/entities/nutrition_target.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_check_in_screen.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_log_screen.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_confirmation_screen.dart';
import 'package:gym_app/features/memberships/presentation/screens/memberships_screen.dart';
import 'package:gym_app/features/notifications/data/datasources/notifications_gateway.dart';
import 'package:gym_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:gym_app/features/notifications/presentation/notifications_controller.dart';
import 'package:gym_app/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/onboarding/presentation/screens/days_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/goal_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/injuries_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/journey_screens.dart';
import 'package:gym_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/place_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:gym_app/features/plan/presentation/screens/client_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:gym_app/features/targets/domain/target_calculator.dart';
import 'package:gym_app/features/targets/presentation/screens/targets_screen.dart';
import 'package:gym_app/features/workouts/domain/plan_seed.dart';
import 'package:gym_app/features/workouts/domain/repositories/session_repository.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_picker_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/muscle_map_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/program_week_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/push_day_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/session_log_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_builder_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_plan_screen.dart';
import 'package:gym_app/features/workouts/presentation/widgets/assign_program_sheet.dart';
import 'package:gym_app/features/workouts/presentation/widgets/exercise_title.dart';
import 'package:gym_app/features/workouts/presentation/widgets/muscle_map_body.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// Design regression tests.
///
/// Each screen is rendered at the reference frame (336 x 684 logical, 2x) and
/// compared with the PNG in test/goldens. Run:
///   flutter test --update-goldens      (re-record after an intended change)
///   flutter test                       (fail if a pixel moved)
Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/Inter-400.ttf',
    'assets/fonts/Inter-500.ttf',
    'assets/fonts/Inter-600.ttf',
    'assets/fonts/Inter-700.ttf',
  ]);
  // Icons need their font loaded explicitly in a widget test, otherwise
  // every Icon renders as an empty square.
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await iconLoader.load();
  }

  // Arabic falls back to Cairo through fontFamilyFallback; a widget test only
  // knows the families it loads here, so Cairo has to be loaded too.
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);

  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
    'assets/fonts/BarlowCondensed-700-italic.ttf',
    'assets/fonts/BarlowCondensed-800-italic.ttf',
  ]);
}

/// The live catalogue rows, fetched from the project itself
/// (tool/fetch_catalogue_fixture.dart writes this file).
List<CatalogueExercise> _liveCatalogue() {
  final raw = jsonDecode(File('test/fixtures/catalogue_live.json').readAsStringSync()) as List;
  return raw.map((r) {
    final m = r as Map<String, dynamic>;
    return CatalogueExercise(
      id: m['id'] as String,
      name: m['name'] as String,
      bodyPart: m['body_part'] as String,
      equipment: m['equipment'] as String,
      targetMuscle: m['target_muscle'] as String?,
      secondaryMuscles: (m['secondary_muscles'] as List).cast<String>(),
      instructions: (m['instructions'] as List).cast<String>(),
      category: m['category'] as String?,
    );
  }).toList();
}

CatalogueExercise _liveRow(String id) =>
    _liveCatalogue().firstWhere((e) => e.id == id);

/// A label burned into the frame, so nobody has to take our word for what the
/// picture is.

/// Pumps [screen], opens [target], and captures the whole app including the
/// route on top. Used for the two frosted pickers, where the point of the
/// golden is the blur reading against the artwork behind it.
Future<void> _shootOpened(
  WidgetTester tester,
  String name,
  Widget screen, {
  required Finder target,
  required Size physical,
  required double dpr,
  double topInset = 0,
}) async {
  tester.view.physicalSize = physical;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: topInset == 0
        ? null
        : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(padding: EdgeInsets.only(top: topInset)),
              child: child!,
            ),
    theme: AppTheme.dark,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));

  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final widget = element.widget as Image;
      await precacheImage(widget.image, element);
    }
  });
  await tester.pump(const Duration(milliseconds: 200));

  await tester.tap(target.first);
  await tester.pumpAndSettle();

  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

Widget _labelled(String text, Widget child,
    {bool top = false, double bottom = 26}) {
  return Stack(
    children: [
      child,
      Positioned(
        left: 12,
        right: 12,
        top: top ? 12 : null,
        bottom: top ? null : bottom,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xF20A0A0A),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Inter',
                    color: Color(0xFFEDEDED),
                    fontSize: 11,
                    letterSpacing: 0.2)),
            ),
          ),
        ),
      ),
    ],
  );
}

/// The same AppTypography styles rendering Arabic and English, so the Arabic
/// face can be compared with the Latin one instead of being taken on trust.
class _LocaleTypographySample extends StatelessWidget {
  const _LocaleTypographySample();

  @override
  Widget build(BuildContext context) {
    Widget block(String code, bool rtl) {
      final arabic = code == 'ar';
      return Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Column(
            crossAxisAlignment:
                rtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(arabic ? 'خطتي' : 'YOUR PLAN',
                  textAlign: rtl ? TextAlign.right : TextAlign.left,
                  style: AppTypography.screenTitleFor(
                      rtl ? TextDirection.rtl : TextDirection.ltr)),
              const SizedBox(height: 10),
              Text(
                  arabic
                      ? 'تمارين هذا الأسبوع جاهزة. ابدأ بالضغط على الصدر ثم الكتف.'
                      : 'This week is ready. Start with chest, then shoulders.',
                  textAlign: rtl ? TextAlign.right : TextAlign.left,
                  style: AppTypography.title.copyWith(fontSize: 16)),
              const SizedBox(height: 8),
              Text(
                  arabic
                      ? '٤٩٩ جنيهًا شهريًا · ٣ تمارين · ١٢ مجموعة'
                      : 'EGP 499 a month · 3 workouts · 12 sets',
                  textAlign: rtl ? TextAlign.right : TextAlign.left,
                  style: AppTypography.subtitle.copyWith(fontSize: 13)),
            ],
          ),
        ),
      );
    }

    return Material(
      color: AppColors.background,
      child: Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          children: [block('en', false), block('ar', true)],
        ),
      ),
    );
  }
}

/// One row of the Arabic sample (catalogue/ar/sample_ar.json), so an Arabic
/// render uses the proposed translation rather than English text.
Map<String, dynamic> _arabicSampleRow(String id) {
  final raw = jsonDecode(File('../catalogue/ar/sample_ar.json').readAsStringSync()) as List;
  return raw.firstWhere((r) => (r as Map)['id'] == id) as Map<String, dynamic>;
}

void _noop() {}

/// A client who filled the questionnaire in: what the coach's list hands the
/// detail screen.
final CoachClient _answeredClient = CoachClient(
  id: 'demo-client',
  fullName: 'Mahmoud Mohamed',
  goal: 'build_muscle',
  goalProfile: GoalProfile(
    createdAt: DateTime(2026, 12, 10),
    completedAt: DateTime(2026, 12, 10),
    answers: const GoalAnswers(
      goal: FitnessGoal.buildMuscle,
      weightKg: 78,
      heightCm: 178,
      age: 24,
      experience: ExperienceLevel.intermediate,
      daysPerWeek: 4,
      environment: TrainingEnvironment.gym,
      injuries: 'Left knee aches on deep squats. Prefers a box squat.',
      preferredTime: 'evening',
      complete: true,
    ),
  ),
);

void main() {
  setUpAll(() async {
    MuscleMapBody.primeForTest(jsonDecode(
        await rootBundle.loadString('assets/data/muscle_paths.json')) as Map<String, dynamic>);
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget screen, {
    Size physical = const Size(672, 1368),
    Locale? locale,
    double dpr = 2.0,
    double topInset = 0,
    String? footer,
    String? tap,
    List<String>? taps,
  }) async {
    if (footer != null) physical = Size(physical.width, physical.height + 34 * dpr);
    tester.view.physicalSize = physical;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: topInset == 0
            ? null
            : (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(padding: EdgeInsets.only(top: topInset)),
                  child: child!,
                ),
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: footer == null
            ? screen
            : Column(
                children: [
                  Expanded(child: screen),
                  Container(
                    height: 34,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    color: const Color(0xFF0A0A0A),
                    child: Text(footer,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9.5,
                            height: 1.2,
                            color: Color(0xFFEDEDED))),
                  ),
                ],
              ),
      ),
    );
    // Decode the bundled images before the frame is captured, otherwise
    // Image.asset widgets come out blank in a widget test.
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        final widget = element.widget as Image;
        await precacheImage(widget.image, element);
      }
    });
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // Optional: press something first, so a golden can show the state after a
    // pick or a tap rather than only the state it opens in.
    for (final label in [...?taps, if (tap != null) tap]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      // Whatever the tap brought in may hold an image of its own (the receipt
      // preview), so decode again before the frame is captured.
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          final widget = element.widget as Image;
          await precacheImage(widget.image, element);
        }
      });
      await tester.pumpAndSettle();
    }

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  const demoPlan = MembershipPlan(
    id: 'demo-pro',
    coachId: 'demo-coach',
    name: 'Pro',
    priceMinor: 129900,
    intervalMonths: 3,
    description: 'Program plus a monthly review.',
    sessionsPerMonth: 4,
    features: ['Everything in Basic', 'Monthly check-in with your coach'],
  );

  // His splash reference is 738x1600; the client screens are compared at
  // 672x1456, which is that frame scaled to the same logical size.
  testWidgets('splash', (tester) async {
    await shoot(tester, 'splash', const SplashScreen(),
        physical: const Size(672, 1456));
  });

  // The splash has to hold its composition on screens that are not his canvas.
  testWidgets('splash on a tall thin phone', (tester) async {
    await shoot(tester, 'splash-tall-phone', const SplashScreen(),
        physical: const Size(640, 1440)); // 0.444, taller than his frame
  });

  testWidgets('splash on a short wide screen', (tester) async {
    await shoot(tester, 'splash-short-wide', const SplashScreen(),
        physical: const Size(720, 1280)); // 16:9 portrait, much wider than the frame
  });

  testWidgets('splash on a tablet', (tester) async {
    await shoot(tester, 'splash-tablet', const SplashScreen(),
        physical: const Size(1024, 1366)); // 0.75, a tablet canvas
  });

  testWidgets('onboarding', (tester) async {
    await shoot(tester, 'onboarding', const OnboardingScreen());
  });

  testWidgets('account type', (tester) async {
    await shoot(
      tester,
      'account-type',
      const ChooseAccountTypeScreen(),
      physical: const Size(672, 1456),
    );
  });

  testWidgets('coaches', (tester) async {
    await shoot(tester, 'coaches', const CoachesScreen(), physical: const Size(672, 1456));
  });

  testWidgets('coach profile', (tester) async {
    await shoot(
      tester,
      'coach-profile',
      const CoachProfileScreen(),
      physical: const Size(672, 1456),
    );
  });

  testWidgets('home', (tester) async {
    // The bell carries a real count, so the golden shows the badge as he sees it.
    final bell = _demoNotifications();
    await bell.load();
    await shoot(tester, 'home', HomeScreen(notifications: bell),
        physical: const Size(672, 1456));
  });

  testWidgets('auth sign in', (tester) async {
    await shoot(
      tester,
      'auth-sign-in',
      const AuthScreen(accountType: AccountType.client),
      physical: const Size(672, 1456),
    );
  });

  testWidgets('auth login', (tester) async {
    await shoot(
      tester,
      'auth-login',
      const AuthScreen(accountType: AccountType.client),
      physical: const Size(672, 1456),
      taps: const ['Sign in'],
    );
  });

  testWidgets('notifications', (tester) async {
    // Loaded before the frame: the screen loads in initState, which a golden
    // would capture before the fake's future resolves.
    final controller = _demoNotifications();
    await controller.load();
    await shoot(
      tester,
      'notifications',
      NotificationsScreen(controller: controller),
      physical: const Size(672, 1456),
    );
  });

  testWidgets('register', (tester) async {
    await shoot(tester, 'register', const RegisterScreen(), physical: const Size(672, 1456));
  });

  testWidgets('goal step', (tester) async {
    await shoot(tester, 'goal-step', const GoalScreen(), physical: const Size(672, 1456));
  });

  testWidgets('days step', (tester) async {
    await shoot(tester, 'days-step', const DaysScreen(), physical: const Size(672, 1456));
  });

  testWidgets('place step', (tester) async {
    await shoot(tester, 'place-step', const PlaceScreen(), physical: const Size(672, 1456));
  });

  testWidgets('injuries step', (tester) async {
    await shoot(tester, 'injuries-step', const InjuriesScreen(), physical: const Size(672, 1456));
  });

  testWidgets('registration success', (tester) async {
    await shoot(tester, 'registration-success', const RegistrationSuccessScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('journey intro', (tester) async {
    await shoot(tester, 'journey-intro', const JourneyIntroScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('workout plan', (tester) async {
    await shoot(tester, 'workout-plan', const WorkoutPlanScreen(), physical: const Size(672, 1456));
  });

  testWidgets('exercise detail', (tester) async {
    await shoot(
        tester,
        'exercise-detail',
        const ExerciseDetailScreen(
          name: 'Barbell Bench Press',
          bodyPart: 'chest',
          equipment: 'barbell',
          setsReps: '4 sets x 10 reps',
          instructions: [
            'Lie on a flat bench with your eyes under the bar and your feet flat on the floor.',
            'Grip the bar slightly wider than shoulder width and unrack it.',
            'Lower the bar to your mid chest, keeping your elbows at about 45 degrees.',
            'Press the bar back up until your arms are straight.',
          ],
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('exercise picker', (tester) async {
    await shoot(
        tester,
        'exercise-picker',
        const ExercisePickerScreen(exercises: [
          CatalogueExercise(id: '0025', name: 'barbell bench press', bodyPart: 'chest', equipment: 'barbell', targetMuscle: 'pectorals'),
          CatalogueExercise(id: '0301', name: 'dumbbell incline press', bodyPart: 'chest', equipment: 'dumbbell', targetMuscle: 'pectorals'),
          CatalogueExercise(id: '0402', name: 'cable fly', bodyPart: 'chest', equipment: 'cable', targetMuscle: 'pectorals'),
          CatalogueExercise(id: '0027', name: 'barbell shoulder press', bodyPart: 'shoulders', equipment: 'barbell', targetMuscle: 'delts'),
          CatalogueExercise(id: '0510', name: 'cable triceps pushdown', bodyPart: 'upper arms', equipment: 'cable', targetMuscle: 'triceps'),
          CatalogueExercise(id: '0612', name: 'barbell row', bodyPart: 'back', equipment: 'barbell', targetMuscle: 'lats'),
          CatalogueExercise(id: '0701', name: 'dumbbell lateral raise', bodyPart: 'shoulders', equipment: 'dumbbell', targetMuscle: 'delts'),
          CatalogueExercise(id: '0803', name: 'pull-up', bodyPart: 'back', equipment: 'body weight', targetMuscle: 'lats'),
        ], initiallySelected: {'0025'}),
        physical: const Size(672, 1456));
  });

  testWidgets('workout builder', (tester) async {
    await shoot(
        tester,
        'workout-builder',
        WorkoutBuilderScreen(items: [
          BuilderItem(catalogueId: '0025', name: 'barbell bench press', sets: 4, reps: '10'),
          BuilderItem(catalogueId: '0301', name: 'dumbbell incline press', sets: 4, reps: '10'),
          BuilderItem(catalogueId: '0027', name: 'barbell shoulder press', sets: 3, reps: '12'),
          BuilderItem(catalogueId: '0510', name: 'cable triceps pushdown', sets: 3, reps: '12'),
        ]),
        physical: const Size(672, 1456));
  });

  testWidgets('workout builder, started from his answers', (tester) async {
    await shoot(
        tester,
        'workout-builder-seeded',
        WorkoutBuilderScreen(
          seed: PlanSeed.fromGoalProfile(_answeredClient.goalProfile),
          items: [
            BuilderItem(catalogueId: '0025', name: 'barbell bench press'),
            BuilderItem(catalogueId: '0301', name: 'dumbbell incline press'),
          ],
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('program week', (tester) async {
    await shoot(tester, 'program-week', ProgramWeekScreen(weeks: 6, onAssign: () {}), physical: const Size(672, 1456));
  });

  testWidgets('assign sheet', (tester) async {
    await shoot(
        tester,
        'assign-sheet',
        Material(
          color: AppColors.background,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AssignProgramSheet(
              initialClientId: 'c1',
              initialStart: DateTime(2026, 12, 14),
              onSend: (_, __, ___) {},
              clients: const [
                (id: 'c1', name: 'Mahmoud Mohamed'),
                (id: 'c2', name: 'Omar Hassan'),
                (id: 'c3', name: 'Youssef Adel'),
              ],
            ),
          ),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('session log', (tester) async {
    await shoot(
        tester,
        'session-log',
        SessionLogScreen(onFinish: () {}, exercises: [
          LoggedExercise(name: 'barbell bench press', sets: 3, reps: '10', status: LogStatus.done),
          LoggedExercise(name: 'dumbbell incline press', sets: 2, reps: '10'),
          LoggedExercise(name: 'cable triceps pushdown', sets: 2, reps: '12', status: LogStatus.skipped),
        ]),
        physical: const Size(672, 1456));
  });

  testWidgets('client detail', (tester) async {
    // Built from the client row the coach's list carries, so the render proves
    // the mapping from the goal profile and not just the layout.
    await shoot(
        tester,
        'client-detail',
        ClientDetailScreen(
          onAssign: () {},
          profile: ClientProfile.fromClient(_answeredClient),
          programTitle: 'Hypertrophy block A',
          programWeek: 2,
          programWeeks: 4,
          lastSession: 'Push Day - 4 of 4 exercises done, bench 60 kg x 10',
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('client detail, no answers yet', (tester) async {
    await shoot(
        tester,
        'client-detail-no-answers',
        ClientDetailScreen(
          onAssign: () {},
          profile: ClientProfile.fromClient(
            const CoachClient(id: 'demo-client-2', fullName: 'Omar Hassan'),
          ),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('membership confirmation, receipt picked', (tester) async {
    await shoot(
        tester,
        'membership-confirmation',
        MembershipConfirmationScreen(
          plan: demoPlan,
          coachName: 'Ahmed Khaled',
          demo: true,
          onPickDocument: () async => PickedDocument(
            name: 'instapay-receipt.jpg',
            extension: 'jpg',
            bytes: File('assets/images/coach1.jpg').readAsBytesSync(),
          ),
        ),
        physical: const Size(672, 1456),
        taps: const ['Upload the receipt picture']);
  });

  testWidgets('membership confirmation, waiting for review', (tester) async {
    await shoot(
        tester,
        'membership-waiting',
        MembershipConfirmationScreen(
          plan: demoPlan,
          coachName: 'Ahmed Khaled',
          demo: true,
          onPickDocument: () async => PickedDocument(
            name: 'instapay-receipt.jpg',
            extension: 'jpg',
            bytes: File('assets/images/coach1.jpg').readAsBytesSync(),
          ),
        ),
        physical: const Size(672, 1456),
        taps: const ['Upload the receipt picture', 'Send for review']);
  });

  testWidgets('progress', (tester) async {
    await shoot(tester, 'progress', const ProgressScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('chat', (tester) async {
    await shoot(tester, 'chat', const ChatScreen(coachName: 'Ahmed Khaled'),
        physical: const Size(672, 1456));
  });

  testWidgets('checkout', (tester) async {
    await shoot(
        tester,
        'checkout',
        const CheckoutScreen(
          coachName: 'Ahmed Khaled',
          plan: MembershipPlan(
            id: 'demo-pro',
            coachId: 'demo-coach',
            name: 'Pro',
            priceMinor: 129900,
            intervalMonths: 3,
            sessionsPerMonth: 4,
          ),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('targets, the coach decision', (tester) async {
    await shoot(
        tester,
        'targets',
        TargetsScreen(
          clientName: 'Mahmoud Mohamed',
          suggestion: TargetCalculator.suggest(
            weightKg: 78.5,
            goal: FitnessGoal.buildMuscle,
            daysPerWeek: 4,
          ),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('form check', (tester) async {
    await shoot(tester, 'form-check', const FormCheckScreen(), physical: const Size(672, 1456));
  });

  testWidgets('memberships', (tester) async {
    await shoot(tester, 'memberships', const MembershipsScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('coach client list', (tester) async {
    await shoot(tester, 'coach-clients', const CoachClientsScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('muscle map', (tester) async {
    await shoot(
        tester,
        'muscle-map',
        const MuscleMapScreen(
          exerciseName: 'Barbell Bench Press',
          targetMuscle: 'pectorals',
          secondaryMuscles: ['triceps', 'shoulders'],
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('client plan', (tester) async {
    AssignedSession s(String id, String title, int day, String status, List<String> ex) =>
        AssignedSession(
          assignmentId: id,
          workoutId: 'w-$id',
          title: title,
          scheduledFor: DateTime(2026, 12, day),
          status: status,
          exercises: [
            for (var i = 0; i < ex.length; i++)
              AssignedExercise(
                  id: '$id-$i', name: ex[i], sets: 4, reps: '10', restSeconds: 60),
          ],
        );
    await shoot(
        tester,
        'client-plan',
        ClientPlanScreen(sessions: [
          s('a1', 'Push Day', 14, 'done',
              ['barbell bench press', 'dumbbell incline press', 'cable fly', 'cable triceps pushdown']),
          s('a2', 'Pull Day', 15, 'done', ['barbell row', 'lat pulldown', 'barbell curl']),
          s('a3', 'Legs', 16, 'scheduled', ['barbell squat', 'leg press', 'romanian deadlift']),
          s('a4', 'Push Day', 18, 'scheduled', ['barbell bench press', 'barbell shoulder press']),
        ]),
        physical: const Size(672, 1456));
  });

  testWidgets('your plan', (tester) async {
    await shoot(tester, 'your-plan', const YourPlanScreen(), physical: const Size(672, 1456));
  });

  testWidgets('push day', (tester) async {
    await shoot(tester, 'push-day', const PushDayScreen(), physical: const Size(672, 1456));
  });

  testWidgets('exercise browse', (tester) async {
    final rows = _liveCatalogue();
    await shoot(
        tester,
        'exercise-browse',
        _labelled(
          'REAL RENDER - running widget tree, live catalogue rows '
          '${rows.map((e) => e.id).join(", ")}',
          ExerciseBrowseScreen(exercises: rows),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('exercise detail lat pulldown', (tester) async {
    final e = _liveRow('0673');
    await shoot(
        tester,
        'exercise-detail-lat-pulldown',
        _labelled(
          'REAL RENDER - running widget tree, catalogue row ${e.id} "${e.name}"',
          ExerciseDetailScreen(
            name: displayExerciseName(e.name),
            bodyPart: e.bodyPart,
            equipment: e.equipment,
            instructions: e.instructions,
            targetMuscle: e.targetMuscle,
            secondaryMuscles: e.secondaryMuscles,
          ),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('exercise browse arabic', (tester) async {
    final rows = _liveCatalogue();
    await shoot(
        tester,
        'exercise-browse-ar',
        _labelled(
          'REAL RENDER - Arabic, RTL, live catalogue rows',
          ExerciseBrowseScreen(exercises: rows),
        ),
        physical: const Size(672, 1456),
        locale: const Locale('ar'));
  });

  testWidgets('locale typography', (tester) async {
    await shoot(
        tester,
        'locale-typography',
        _labelled(
          'REAL RENDER - same styles, Arabic (Cairo fallback) and English',
          const _LocaleTypographySample(),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('meal log', (tester) async {
    final day = DateTime(2026, 12, 14);
    MealEntry e(String id, MealSlot slot, String name, double amount, String unit,
            double kcal, double p, double c, double f, {String? foodId}) =>
        MealEntry(
          id: id,
          eatenOn: day,
          slot: slot,
          name: name,
          amount: amount,
          unit: unit,
          energyKcal: kcal,
          proteinG: p,
          carbG: c,
          fatG: f,
          foodId: foodId,
        );

    await shoot(
        tester,
        'meal-log',
        _labelled(
          'REAL RENDER - client day view, one free-text meal with its own numbers',
          MealLogScreen(
            day: day,
            entries: [
              e('1', MealSlot.breakfast, 'Oats with milk', 80, 'g', 312, 11, 48, 8, foodId: 'usda-1'),
              e('2', MealSlot.breakfast, 'Boiled eggs', 2, 'pcs', 156, 13, 1, 11, foodId: 'usda-2'),
              e('3', MealSlot.lunch, 'Koshari, home made', 1, 'plate', 620, 22, 104, 14),
              e('4', MealSlot.dinner, 'Grilled chicken breast', 180, 'g', 297, 56, 0, 6, foodId: 'usda-3'),
            ],
            target: NutritionTarget(
              effectiveFrom: day,
              energyKcal: 2200,
              proteinG: 165,
              carbG: 240,
              fatG: 70,
              approvedByCoach: true,
            ),
            photos: const {MealSlot.lunch: 1},
          ),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('exercise detail full english', (tester) async {
    final e = _liveRow('0085');
    await shoot(
        tester,
        'exercise-detail-full-en',
        _labelled(
          'REAL RENDER - full page, catalogue row ${e.id} "${e.name}"',
          top: true,
          ExerciseDetailScreen(
            name: displayExerciseName(e.name),
            bodyPart: e.bodyPart,
            equipment: e.equipment,
            instructions: e.instructions,
            targetMuscle: e.targetMuscle,
            secondaryMuscles: e.secondaryMuscles,
          ),
        ),
        physical: const Size(672, 2280));
  });

  testWidgets('exercise detail full arabic', (tester) async {
    final e = _liveRow('0085');
    final ar = _arabicSampleRow('0085');
    await shoot(
        tester,
        'exercise-detail-full-ar',
        _labelled(
          'REAL RENDER - full page in Arabic, catalogue row ${e.id}. '
          'Arabic text from the 20-row sample; the other 1,302 rows are not translated yet.',
          top: true,
          ExerciseDetailScreen(
            name: ar['name_ar'] as String,
            bodyPart: ar['body_part_ar'] as String,
            equipment: ar['equipment_ar'] as String,
            instructions: (ar['instructions_ar'] as List).cast<String>(),
            targetMuscle: e.targetMuscle,
            secondaryMuscles: e.secondaryMuscles,
          ),
        ),
        physical: const Size(672, 1740),
        locale: const Locale('ar'));
  });

  // His MEAL CHECK-IN reference is a 756x1344 frame with a status bar, so this
  // golden is shot at that canvas with a 44pt inset and nothing drawn over the
  // screen; the label lives in the side-by-side comparison instead.
  testWidgets('meal check in - empty photo', (tester) async {
    await shoot(tester, 'meal-check-in',
        const MealCheckInScreen(coachName: 'Ahmed Khaled'),
        physical: const Size(756, 1344), topInset: 44);
  });


  // His coach-flow sheet is three phones in one 1536x1024 image. Each phone is
  // 466x978 px; at 390pt wide that is a 1.195 pixel ratio, so these goldens are
  // captured at his canvas size and compare 1:1 with the crop.
  const coachPhysical = Size(466, 978);
  const coachDpr = 466 / 390;

  testWidgets('become a coach', (tester) async {
    await shoot(
        tester,
        'become-a-coach',
        const BecomeCoachScreen(onRegister: _noop),
        physical: coachPhysical,
        dpr: coachDpr,
        topInset: 44,
        footer: 'REAL RENDER - coach entry: hero, benefit cards, red pill');
  });

  testWidgets('coach registration receipt step', (tester) async {
    // A receipt he has just picked: the preview is drawn from the same bytes
    // the upload sends, so what the golden shows is what the admin receives.
    final receipt = File('test/fixtures/transfer_receipt.jpg').readAsBytesSync();
    await shoot(
        tester,
        'coach-registration-step3-receipt',
        CoachRegistrationScreen(
          initialStep: 2,
          initial: CoachApplication(
            fullName: 'Ahmed Khaled',
            email: 'ahmed.khaled@example.com',
            phone: '0102 311 7751',
            country: 'Egypt',
            dateOfBirth: DateTime(1996, 4, 18),
          ),
          onPickDocument: () async => StoredDocument(
            path: 'coach-docs/receipt.jpg',
            name: 'transfer_receipt.jpg',
            bytes: receipt,
            extension: 'jpg',
          ),
        ),
        tap: 'Upload the receipt photo',
        physical: coachPhysical,
        dpr: coachDpr,
        topInset: 44,
        footer: 'REAL RENDER - step 3 of 3, the transfer receipt picked and previewed');
  });

  testWidgets('coach registration personal step', (tester) async {
    await shoot(
        tester,
        'coach-registration-step1',
        CoachRegistrationScreen(
          initial: CoachApplication(
            fullName: 'Ahmed Khaled',
            email: 'ahmed.khaled@example.com',
            phone: '0102 311 7751',
            country: 'Egypt',
            dateOfBirth: DateTime(1996, 4, 18),
          ),
        ),
        physical: coachPhysical,
        dpr: coachDpr,
        topInset: 44,
        footer: 'REAL RENDER - step 1 of 3, personal information, pickers filled');
  });

  testWidgets('coach registration professional step', (tester) async {
    await shoot(
        tester,
        'coach-registration',
        const CoachRegistrationScreen(
          initialStep: 1,
          initial: CoachApplication(
            fullName: 'Ahmed Khaled',
            email: 'ahmed.khaled@example.com',
            phone: '0102 311 7751',
            country: 'Egypt',
            dateOfBirth: null,
            specialities: ['Strength', 'Fat loss', 'Mobility'],
            yearsExperience: 10,
            certifications: 'NASM-CPT, CSCS',
            bio: 'Ten years coaching lifters from their first squat to their '
                'first meet. Programs built around your week, not mine.',
          ),
        ),
        physical: coachPhysical,
        dpr: coachDpr,
        topInset: 44,
        footer: 'REAL RENDER - step 2 of 3, specialities, experience, '
            'certifications and bio filled');
  });

  // The same two steps again at real phone size, 1008x2400, so the copy can be
  // read at native resolution instead of a downscaled sheet crop.
  testWidgets('coach registration step 2 at phone size', (tester) async {
    await shoot(
        tester,
        'coach-registration-step2-3x',
        const CoachRegistrationScreen(
          initialStep: 1,
          initial: CoachApplication(
            fullName: 'Ahmed Khaled',
            email: 'ahmed.khaled@example.com',
            phone: '0102 311 7751',
            country: 'Egypt',
            specialities: ['Strength', 'Fat loss', 'Mobility'],
            yearsExperience: 10,
            certifications: 'NASM-CPT, CSCS',
            bio: 'Ten years coaching lifters from their first squat to their '
                'first meet. Programs built around your week, not mine.',
          ),
        ),
        physical: const Size(1008, 2400),
        dpr: 3,
        topInset: 44);
  });

  testWidgets('coach registration step 3 at phone size', (tester) async {
    final receipt = File('test/fixtures/transfer_receipt.jpg').readAsBytesSync();
    await shoot(
        tester,
        'coach-registration-step3-3x',
        CoachRegistrationScreen(
          initialStep: 2,
          initial: CoachApplication(
            fullName: 'Ahmed Khaled',
            email: 'ahmed.khaled@example.com',
            phone: '0102 311 7751',
            country: 'Egypt',
            dateOfBirth: DateTime(1996, 4, 18),
            specialities: ['Strength', 'Fat loss', 'Mobility'],
            yearsExperience: 10,
            certifications: 'NASM-CPT, CSCS',
            bio: 'Ten years coaching lifters from their first squat to their '
                'first meet. Programs built around your week, not mine.',
          ),
          onPickDocument: () async => StoredDocument(
            path: 'coach-docs/nasm-cpt.jpg',
            name: 'nasm-cpt.jpg',
            bytes: receipt,
            extension: 'jpg',
          ),
        ),
        tap: 'Upload the receipt photo',
        physical: const Size(1008, 2400),
        dpr: 3,
        topInset: 44);
  });

  testWidgets('coach registration success', (tester) async {
    await shoot(
        tester,
        'coach-registration-success',
        const CoachRegistrationSuccessScreen(onGoToDashboard: _noop),
        physical: coachPhysical,
        dpr: coachDpr,
        topInset: 0);
  });

  // The two pickers, opened over his gym artwork so the blur can be judged
  // where the image is busiest.
  testWidgets('coach date picker (frosted)', (tester) async {
    await _shootOpened(tester, 'coach-date-picker', const CoachRegistrationScreen(),
        target: find.textContaining('Date of Birth'),
        physical: coachPhysical,
        dpr: coachDpr,
        topInset: 44);
  });

  testWidgets('coach country sheet (frosted)', (tester) async {
    await _shootOpened(tester, 'coach-country-sheet', const CoachRegistrationScreen(),
        target: find.textContaining('Country'),
        physical: coachPhysical,
        dpr: coachDpr,
        topInset: 44);
  });

  // A month that starts on a Sunday, over the artwork: day 1 must sit in the
  // first column. This is the visual half of the calendar-grid unit test.
  testWidgets('date picker, month starting on Sunday', (tester) async {
    await shoot(
        tester,
        'coach-date-picker-sunday',
        Stack(
          children: [
            const GymBackdrop(),
            Center(
              child: FrostedPanel(
                child: FrostedDatePicker(
                  initialDate: DateTime(2026, 11, 1),
                  firstDate: DateTime(1940),
                  lastDate: DateTime(2030, 12, 31),
                  title: 'Date of Birth',
                ),
              ),
            ),
          ],
        ),
        physical: coachPhysical,
        dpr: coachDpr,
        topInset: 44);
  });
}

/// Two decisions and one already read, so the golden shows the badge, the
/// unread state and the difference between them.
class _DemoNotificationsGateway implements NotificationsGateway {
  @override
  Future<List<Map<String, dynamic>>> selectRows() async => const [
        // A message the admin wrote: one block of text, no title of its own.
        {
          'id': 'n4',
          'kind': 'announcement',
          'title': null,
          'body': 'الباب هيتقفل الساعة 10 بالليل من يوم الخميس، فالتمرين بدري.',
          'application_id': null,
          'subscription_id': null,
          'read_at': null,
          'created_at': '2026-12-14T07:40:00Z',
        },
        {
          'id': 'n3',
          'kind': 'subscription_rejected',
          'title': 'Receipt refused',
          'body': 'The photo is cut off at the amount. Send a clearer one.',
          'application_id': null,
          'subscription_id': 'sub-1',
          'read_at': null,
          'created_at': '2026-12-14T06:20:00Z',
        },
        {
          'id': 'n2',
          'kind': 'application_approved',
          'title': 'Application approved',
          'body': null,
          'application_id': 'app-1',
          'subscription_id': null,
          'read_at': null,
          'created_at': '2026-12-13T18:05:00Z',
        },
        {
          'id': 'n1',
          'kind': 'subscription_approved',
          'title': 'Subscription active',
          'body': null,
          'application_id': null,
          'subscription_id': 'sub-0',
          'read_at': '2026-12-12T09:00:00Z',
          'created_at': '2026-12-12T08:40:00Z',
        },
      ];

  @override
  Stream<List<Map<String, dynamic>>> watchRows() => const Stream.empty();

  @override
  Future<void> updateReadAt(String id, DateTime at) async {}

  @override
  Future<void> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
  }) async {}

  @override
  Future<void> deleteDeviceToken(String token) async {}
}

NotificationsController _demoNotifications() => NotificationsController(
      repository: NotificationsRepositoryImpl(_DemoNotificationsGateway()),
    );
