// The client app after signing in: the coach, his tiers and the receipt step,
// the plan, the progress, the library, a movement, a session, the meal day, the
// targets and the chat. Offline and fixed.
//
//   flutter test --no-pub tool/client_flow_batch2_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_filters.dart';
import 'package:gym_app/features/catalogue/domain/repositories/catalogue_repository.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/meals/domain/entities/meal_entry.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_log_screen.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_cubit.dart';
import 'package:gym_app/features/progress/presentation/progress_cubit.dart';
import 'package:gym_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:gym_app/features/targets/domain/entities/target_suggestion.dart';
import 'package:gym_app/features/targets/presentation/screens/targets_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/workout_detail_cubit.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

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
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
  ]);
  for (final path in [
    '/workspace/flutter-sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]) {
    final iconFile = File(path);
    if (!iconFile.existsSync()) continue;
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
    break;
  }
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  await tester.pumpAndSettle();
}

Future<void> _shoot(WidgetTester tester, String name) async {
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/batch2-$name.png'));
}

const Coach _coach = Coach(
  id: 'c-1',
  headline: 'مدرب قوة وتغذية',
  displayName: 'Ahmed Khaled',
  specialty: 'قوة',
  yearsExperience: 8,
  rating: 4.9,
  reviewsCount: 124,
  clientsCount: 34,
  sessionsPerWeek: 4,
);

final MembershipPlan _plan = const MembershipPlan(
  id: 'p-1',
  coachId: 'c-1',
  name: 'Gold',
  nameAr: 'ذهبي',
  priceMinor: 150000,
  intervalMonths: 1,
  sessionsPerMonth: 12,
  features: ['12 sessions', 'Meal plan', 'Chat support'],
  featuresAr: ['١٢ حصة', 'خطة تغذية', 'متابعة على الشات'],
);

final DateTime _today = DateTime(2026, 12, 27);

final List<MealEntry> _meals = [
  MealEntry(
      id: 'm-1',
      eatenOn: _today,
      slot: MealSlot.breakfast,
      name: 'شوفان باللبن والموز',
      amount: 250,
      unit: 'جم',
      energyKcal: 420,
      proteinG: 22,
      carbG: 58,
      fatG: 10),
  MealEntry(
      id: 'm-2',
      eatenOn: _today,
      slot: MealSlot.lunch,
      name: 'صدور دجاج مع أرز وسلطة',
      amount: 450,
      unit: 'جم',
      energyKcal: 720,
      proteinG: 55,
      carbG: 70,
      fatG: 18),
  MealEntry(
      id: 'm-3',
      eatenOn: _today,
      slot: MealSlot.snack,
      name: 'زبادي يوناني مع لوز',
      amount: 200,
      unit: 'جم',
      energyKcal: 310,
      proteinG: 18,
      carbG: 14,
      fatG: 19),
];

const List<CatalogueExercise> _exercises = [
  CatalogueExercise(
      id: 'e-1',
      name: 'Bench press',
      nameAr: 'بنش برس',
      bodyPart: 'Chest',
      bodyPartAr: 'الصدر',
      equipment: 'Barbell',
      equipmentAr: 'بار',
      targetMuscle: 'Chest'),
  CatalogueExercise(
      id: 'e-2',
      name: 'Incline dumbbell press',
      nameAr: 'بنش دمبل عالي',
      bodyPart: 'Chest',
      bodyPartAr: 'الصدر',
      equipment: 'Dumbbell',
      equipmentAr: 'دمبل',
      targetMuscle: 'Chest'),
  CatalogueExercise(
      id: 'e-3',
      name: 'Cable fly',
      nameAr: 'كابل فلاي',
      bodyPart: 'Chest',
      bodyPartAr: 'الصدر',
      equipment: 'Cable',
      equipmentAr: 'كابل',
      targetMuscle: 'Chest'),
  CatalogueExercise(
      id: 'e-4',
      name: 'Lat pulldown',
      nameAr: 'سحب علوي',
      bodyPart: 'Back',
      bodyPartAr: 'الظهر',
      equipment: 'Cable',
      equipmentAr: 'كابل',
      targetMuscle: 'Lats'),
  CatalogueExercise(
      id: 'e-5',
      name: 'Barbell row',
      nameAr: 'تجديف بالبار',
      bodyPart: 'Back',
      bodyPartAr: 'الظهر',
      equipment: 'Barbell',
      equipmentAr: 'بار',
      targetMuscle: 'Back'),
  CatalogueExercise(
      id: 'e-6',
      name: 'Squat',
      nameAr: 'سكوات',
      bodyPart: 'Legs',
      bodyPartAr: 'الأرجل',
      equipment: 'Barbell',
      equipmentAr: 'بار',
      targetMuscle: 'Quads'),
];

/// The catalogue the library draws from, handed over without a server.
class _Catalogue implements CatalogueRepository {
  @override
  Future<List<CatalogueExercise>> browse(
          {String query = '',
          String? bodyPart,
          String? equipment,
          String? target,
          int limit = 50,
          int page = 1}) async =>
      _exercises;

  @override
  Future<CatalogueExercise?> byId(String id) async => null;
  @override
  Future<int> count(
      {String query = '',
      String? bodyPart,
      String? equipment,
      String? target}) async =>
      (await browse(query: query, bodyPart: bodyPart, equipment: equipment))
          .length;


  // The capture asks the screen for the values its sheets offer. They come off
  // the rows this harness already holds, which is what the real repository does
  // with /catalogue/meta.
  @override
  Future<CatalogueFilters> filters() async => CatalogueFilters(
        bodyParts: {for (final r in _exercises) r.bodyPart}.toList()..sort(),
        equipment: {for (final r in _exercises) r.equipment}.toList()..sort(),
        targetMuscles: {
          for (final r in _exercises)
            if ((r.targetMuscle ?? '').isNotEmpty) r.targetMuscle!,
        }.toList()
          ..sort(),
      );
}

/// The session the coach assigned, handed over without a server.
class _DetailSource extends ApiWorkoutDetailSource {
  _DetailSource() : super(ApiClient(tokenStore: InMemoryTokenStore()));

  @override
  Future<WorkoutDetail> load(String assignmentId) async => const WorkoutDetail(
        assignmentId: 'a-1',
        title: 'Push day',
        coachName: 'Ahmed Khaled',
        focus: ['Chest', 'Shoulders', 'Triceps'],
        exercises: [
          DetailExercise(id: 'x-1', name: 'Bench press', nameAr: 'بنش برس', sets: 4, reps: '10', targetMuscle: 'Chest', targetMuscleAr: 'الصدر', bodyPart: 'Chest', bodyPartAr: 'الصدر', equipment: 'Barbell', equipmentAr: 'بار', targetWeightKg: 60, restSeconds: 90),
          DetailExercise(id: 'x-2', name: 'Incline dumbbell press', nameAr: 'بنش دمبل عالي', sets: 3, reps: '12', targetMuscle: 'Chest', targetMuscleAr: 'الصدر', bodyPart: 'Chest', bodyPartAr: 'الصدر', equipment: 'Dumbbell', equipmentAr: 'دمبل', targetWeightKg: 22, restSeconds: 75),
          DetailExercise(id: 'x-3', name: 'Cable fly', nameAr: 'كابل فلاي', sets: 3, reps: '15', targetMuscle: 'Chest', targetMuscleAr: 'الصدر', bodyPart: 'Chest', bodyPartAr: 'الصدر', equipment: 'Cable', equipmentAr: 'كابل', targetWeightKg: 15, restSeconds: 60),
          DetailExercise(id: 'x-4', name: 'Shoulder press', nameAr: 'كتف أمامي', sets: 4, reps: '10', targetMuscle: 'Shoulders', targetMuscleAr: 'الأكتاف', bodyPart: 'Shoulders', bodyPartAr: 'الأكتاف', equipment: 'Dumbbell', equipmentAr: 'دمبل', targetWeightKg: 20, restSeconds: 75),
        ],
      );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('01 coach profile', (tester) async {
    await _pump(tester, const CoachProfileScreen(coach: _coach));
    await _shoot(tester, '01-coach-profile-ar');
  });

  testWidgets('02 the receipt step', (tester) async {
    await _pump(tester, CheckoutScreen(plan: _plan, coachName: 'Ahmed Khaled'));
    await _shoot(tester, '02-checkout-receipt-ar');
  });

  testWidgets('03 the plan', (tester) async {
    await _pump(tester, YourPlanScreen(controller: WeekPlanCubit(null)));
    await _shoot(tester, '03-plan-ar');
  });

  testWidgets('04 the progress', (tester) async {
    await _pump(tester, ProgressScreen(controller: ProgressCubit(null)));
    await _shoot(tester, '04-progress-ar');
  });

  testWidgets('05 the library', (tester) async {
    await _pump(
        tester, AllExercisesScreen(browse: BrowseCatalogue(_Catalogue())));
    await _shoot(tester, '05-library-ar');
  });

  testWidgets('06 a movement', (tester) async {
    await _pump(
        tester,
        const ExerciseDetailScreen(
          name: 'Bench press',
          bodyPart: 'Chest',
          equipment: 'Barbell',
          targetMuscle: 'Chest',
          setsReps: '4 × 10',
        ));
    await _shoot(tester, '06-exercise-ar');
  });

  testWidgets('07 a session', (tester) async {
    final cubit = WorkoutDetailCubit(_DetailSource(), 'a-1');
    await cubit.load();
    await _pump(tester, WorkoutDetailScreen(assignmentId: 'a-1', controller: cubit));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump();
    await _shoot(tester, '07-session-ar');
  });

  testWidgets('08 the meal day', (tester) async {
    await _pump(
        tester,
        MealLogScreen(
          day: DateTime(2026, 12, 27),
          entries: _meals,
          onAddEntry: (_) {},
          onAddPhoto: (_) {},
        ));
    await _shoot(tester, '08-meal-day-ar');
  });

  testWidgets('09 the targets', (tester) async {
    await _pump(
        tester,
        const TargetsScreen(
          clientName: 'Mahmoud',
          suggestion: TargetSuggestion(
            energyKcal: 2400,
            proteinG: 180,
            carbG: 260,
            fatG: 70,
            inputs: TargetInputs(weightKg: 78, daysPerWeek: 4, heightCm: 178, age: 24),
          ),
        ));
    await _shoot(tester, '09-targets-ar');
  });

  testWidgets('10 the chat', (tester) async {
    await _pump(tester, const ChatScreen(coachName: 'Ahmed Khaled'));
    await _shoot(tester, '10-chat-ar');
  });
}
