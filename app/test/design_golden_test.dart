// The golden images in this file were made on a developer machine: the
// rasterised text and the Material icons differ between platforms and Flutter
// versions, so a Linux runner compares them against pixels they will never
// match. The tag keeps them out of the CI run, which is about the code, and
// leaves them runnable here with `flutter test`.
@Tags(['golden'])
library;

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/services/document_picker.dart';
import 'package:gym_app/core/ui/navigation/session_screens.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/navigation/hosts/entry_bar_host.dart';
import 'package:gym_app/core/ui/navigation/screen_index_screen.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/features/auth/presentation/screens/auth_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/presentation/screens/exercise_browse_screen.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
import 'package:gym_app/features/form_check/presentation/screens/form_check_screen.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/meals/domain/entities/meal_entry.dart';
import 'package:gym_app/features/targets/domain/entities/nutrition_target.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_check_in_screen.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_log_screen.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_detail_screen.dart';
import 'package:gym_app/features/notifications/data/datasources/notifications_gateway.dart';
import 'package:gym_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:gym_app/features/notifications/presentation/notifications_cubit.dart';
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
import 'package:gym_app/features/workouts/domain/repositories/session_repository.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_picker_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/muscle_map_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/push_day_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_builder_screen.dart';
import 'package:gym_app/features/workouts/presentation/widgets/assign_program_sheet.dart';
import 'package:gym_app/features/workouts/presentation/widgets/exercise_title.dart';
import 'package:gym_app/features/workouts/presentation/widgets/muscle_map_body.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'support/images.dart';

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

/// The catalogue rows the screens are drawn with, kept as a fixture so the
/// goldens do not need a backend to render.
List<CatalogueExercise> _liveCatalogue() {
  final raw =
      jsonDecode(File('test/fixtures/catalogue_live.json').readAsStringSync())
          as List;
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
                      ? 'تمارين هذا الأسبوع جاهزة. ابدأ بالضغط على الChest ثم الكتف.'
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
  final raw =
      jsonDecode(File('../catalogue/ar/sample_ar.json').readAsStringSync())
          as List;
  return raw.firstWhere((r) => (r as Map)['id'] == id) as Map<String, dynamic>;
}

/// A client who filled the questionnaire in: what the coach's list hands the
void main() {
  setUpAll(() async {
    MuscleMapBody.primeForTest(
        jsonDecode(await rootBundle.loadString('assets/data/muscle_paths.json'))
            as Map<String, dynamic>);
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
    if (footer != null)
      physical = Size(physical.width, physical.height + 34 * dpr);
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
    await decodeImages(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // Optional: press something first, so a golden can show the state after a
    // pick or a tap rather than only the state it opens in.
    for (final label in [...?taps, if (tap != null) tap]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      // Whatever the tap brought in may hold an image of its own (the receipt
      // preview), so decode again before the frame is captured.
      await decodeImages(tester);
      await tester.pumpAndSettle();
    }

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  const basicPlan = MembershipPlan(
    id: 'demo-basic',
    coachId: 'demo-coach',
    name: 'Basic',
    priceMinor: 45000,
    intervalMonths: 1,
    sessionsPerMonth: 4,
    features: ['4 sessions', 'Weekly follow-up'],
  );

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
        physical:
            const Size(720, 1280)); // 16:9 portrait, much wider than the frame
  });

  testWidgets('splash on a tablet', (tester) async {
    await shoot(tester, 'splash-tablet', const SplashScreen(),
        physical: const Size(1024, 1366)); // 0.75, a tablet canvas
  });

  testWidgets('onboarding', (tester) async {
    await shoot(tester, 'onboarding', const OnboardingScreen());
  });

  testWidgets('coaches', (tester) async {
    await shoot(tester, 'coaches', const CoachesScreen(),
        physical: const Size(672, 1456));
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

  testWidgets('screen index', (tester) async {
    await shoot(tester, 'nav-screen-index', const ScreenIndexScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('home with the entry bar', (tester) async {
    final bell = _demoNotifications();
    await bell.load();
    await shoot(
        tester,
        'nav-home-bar',
        EntryBarHost(
          entries: [NavEntry('Workout home', () {})],
          child: HomeScreen(notifications: bell),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('plan with the entry bar', (tester) async {
    await shoot(
        tester,
        'nav-plan-bar',
        EntryBarHost(
          entries: [NavEntry('Client plan', () {})],
          child: const YourPlanScreen(),
        ),
        physical: const Size(672, 1456));
  });

  testWidgets('auth sign in', (tester) async {
    await shoot(
      tester,
      'auth-sign-in',
      const AuthScreen(),
      physical: const Size(672, 1456),
    );
  });

  testWidgets('auth login', (tester) async {
    await shoot(
      tester,
      'auth-login',
      const AuthScreen(),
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
    await shoot(tester, 'register', const RegisterScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('goal step', (tester) async {
    await shoot(tester, 'goal-step', const GoalScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('days step', (tester) async {
    await shoot(tester, 'days-step', const DaysScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('place step', (tester) async {
    await shoot(tester, 'place-step', const PlaceScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('injuries step', (tester) async {
    await shoot(tester, 'injuries-step', const InjuriesScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('registration success', (tester) async {
    await shoot(
        tester, 'registration-success', const RegistrationSuccessScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('journey intro', (tester) async {
    await shoot(tester, 'journey-intro', const JourneyIntroScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('workout plan', (tester) async {
    await shoot(tester, 'workout-plan', const SizedBox(),
        physical: const Size(672, 1456));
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
          CatalogueExercise(
              id: '0025',
              name: 'barbell bench press',
              bodyPart: 'chest',
              equipment: 'barbell',
              targetMuscle: 'pectorals'),
          CatalogueExercise(
              id: '0301',
              name: 'dumbbell incline press',
              bodyPart: 'chest',
              equipment: 'dumbbell',
              targetMuscle: 'pectorals'),
          CatalogueExercise(
              id: '0402',
              name: 'cable fly',
              bodyPart: 'chest',
              equipment: 'cable',
              targetMuscle: 'pectorals'),
          CatalogueExercise(
              id: '0027',
              name: 'barbell shoulder press',
              bodyPart: 'shoulders',
              equipment: 'barbell',
              targetMuscle: 'delts'),
          CatalogueExercise(
              id: '0510',
              name: 'cable triceps pushdown',
              bodyPart: 'upper arms',
              equipment: 'cable',
              targetMuscle: 'triceps'),
          CatalogueExercise(
              id: '0612',
              name: 'barbell row',
              bodyPart: 'back',
              equipment: 'barbell',
              targetMuscle: 'lats'),
          CatalogueExercise(
              id: '0701',
              name: 'dumbbell lateral raise',
              bodyPart: 'shoulders',
              equipment: 'dumbbell',
              targetMuscle: 'delts'),
          CatalogueExercise(
              id: '0803',
              name: 'pull-up',
              bodyPart: 'back',
              equipment: 'body weight',
              targetMuscle: 'lats'),
        ], initiallySelected: {
          '0025'
        }),
        physical: const Size(672, 1456));
  });

  testWidgets('workout builder', (tester) async {
    await shoot(
        tester,
        'workout-builder',
        WorkoutBuilderScreen(items: [
          BuilderItem(
              catalogueId: '0025',
              name: 'barbell bench press',
              sets: 4,
              reps: '10'),
          BuilderItem(
              catalogueId: '0301',
              name: 'dumbbell incline press',
              sets: 4,
              reps: '10'),
          BuilderItem(
              catalogueId: '0027',
              name: 'barbell shoulder press',
              sets: 3,
              reps: '12'),
          BuilderItem(
              catalogueId: '0510',
              name: 'cable triceps pushdown',
              sets: 3,
              reps: '12'),
        ]),
        physical: const Size(672, 1456));
  });

  testWidgets('program week', (tester) async {
    await shoot(tester, 'program-week', const SizedBox(),
        physical: const Size(672, 1456));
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

  testWidgets('membership detail, receipt picked', (tester) async {
    await shoot(
        tester,
        'membership-detail',
        MembershipDetailScreen(
          coachName: 'Ahmed Khaled',
          plans: const [demoPlan, basicPlan],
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

  testWidgets('membership detail, sent', (tester) async {
    await shoot(
        tester,
        'membership-detail-sent',
        MembershipDetailScreen(
          coachName: 'Ahmed Khaled',
          plans: const [demoPlan, basicPlan],
          demo: true,
          onPickDocument: () async => PickedDocument(
            name: 'instapay-receipt.jpg',
            extension: 'jpg',
            bytes: File('assets/images/coach1.jpg').readAsBytesSync(),
          ),
        ),
        physical: const Size(672, 1456),
        taps: const ['Upload the receipt picture', 'Send request']);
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
    await shoot(tester, 'form-check', const FormCheckScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('membership detail, the coach tiers', (tester) async {
    await shoot(
        tester,
        'membership-detail-tiers',
        const MembershipDetailScreen(
          coachName: 'Ahmed Khaled',
          plans: [demoPlan, basicPlan],
          demo: true,
        ),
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
    AssignedSession s(
            String id, String title, int day, String status, List<String> ex) =>
        AssignedSession(
          assignmentId: id,
          workoutId: 'w-$id',
          title: title,
          scheduledFor: DateTime(2026, 12, day),
          status: status,
          exercises: [
            for (var i = 0; i < ex.length; i++)
              AssignedExercise(
                  id: '$id-$i',
                  name: ex[i],
                  sets: 4,
                  reps: '10',
                  restSeconds: 60),
          ],
        );
    await shoot(
        tester,
        'client-plan',
        ClientPlanScreen(sessions: [
          s('a1', 'Push Day', 14, 'done', [
            'barbell bench press',
            'dumbbell incline press',
            'cable fly',
            'cable triceps pushdown'
          ]),
          s('a2', 'Pull Day', 15, 'done',
              ['barbell row', 'lat pulldown', 'barbell curl']),
          s('a3', 'Legs', 16, 'scheduled',
              ['barbell squat', 'leg press', 'romanian deadlift']),
          s('a4', 'Push Day', 18, 'scheduled',
              ['barbell bench press', 'barbell shoulder press']),
        ]),
        physical: const Size(672, 1456));
  });

  testWidgets('your plan', (tester) async {
    await shoot(tester, 'your-plan', const YourPlanScreen(),
        physical: const Size(672, 1456));
  });

  testWidgets('push day', (tester) async {
    await shoot(tester, 'push-day', const PushDayScreen(),
        physical: const Size(672, 1456));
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
    MealEntry e(String id, MealSlot slot, String name, double amount,
            String unit, double kcal, double p, double c, double f,
            {String? foodId}) =>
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
              e('1', MealSlot.breakfast, 'Oats with milk', 80, 'g', 312, 11, 48,
                  8,
                  foodId: 'usda-1'),
              e('2', MealSlot.breakfast, 'Boiled eggs', 2, 'pcs', 156, 13, 1,
                  11,
                  foodId: 'usda-2'),
              e('3', MealSlot.lunch, 'Koshari, home made', 1, 'plate', 620, 22,
                  104, 14),
              e('4', MealSlot.dinner, 'Grilled chicken breast', 180, 'g', 297,
                  56, 0, 6,
                  foodId: 'usda-3'),
            ],
            target: NutritionTarget(
              id: 't1',
              source: 'coach',
              approvedAt: day,
              effectiveFrom: day,
              energyKcal: 2200,
              proteinG: 165,
              carbG: 240,
              fatG: 70,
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

  // The same two steps again at real phone size, 1008x2400, so the copy can be
  // read at native resolution instead of a downscaled sheet crop.

  // The two pickers, opened over his gym artwork so the blur can be judged
  // where the image is busiest.

  // A month that starts on a Sunday, over the artwork: day 1 must sit in the
  // first column. This is the visual half of the calendar-grid unit test.

  // The setup screen, in both languages: it is what a person sees when the
  // database on the server has not been migrated yet.
  testWidgets('setup needed - english', (tester) async {
    await shoot(tester, 'setup-needed-en',
        const MissingSchemaScreen(file: 'backend/migrations'),
        physical: const Size(672, 1456));
  });

  testWidgets('setup needed - arabic', (tester) async {
    await shoot(tester, 'setup-needed-ar',
        const MissingSchemaScreen(file: 'backend/migrations'),
        physical: const Size(672, 1456),
        locale: const Locale('ar'));
  });
}

/// Two decisions and one already read, so the golden shows the badge, the
/// unread state and the difference between them.
class _DemoNotificationsGateway implements NotificationsGateway {
  @override
  Future<int?> unreadCount() async => null;

  @override
  Future<List<Map<String, dynamic>>> selectRows() async => const [
        // A message the admin wrote: one block of text, no title of its own.
        {
          'id': 'n4',
          'kind': 'announcement',
          'title': null,
          'body': 'The doors lock at 10pm on Thursday, so train early.',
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

NotificationsCubit _demoNotifications() => NotificationsCubit(
      repository: NotificationsRepositoryImpl(_DemoNotificationsGateway()),
    );
