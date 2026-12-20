import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_detail_screen.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/features/form_check/presentation/screens/form_check_screen.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_check_in_screen.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_log_screen.dart';
import 'package:gym_app/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:gym_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_builder_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// Independent visual baselines, kept outside test/goldens on purpose.
///
/// A golden only proves a screen did not move since it was last recorded, and
/// the record itself can be wrong: the subscription screen's golden was already
/// out of date with its own code when it was imported, so 49 green goldens said
/// nothing about the design being the owner's. These pictures are taken before a
/// refactor and compared by eye after it, and they live in docs/ so they are
/// read as evidence rather than as a test fixture.
///
/// Record:  flutter test tool/visual_baseline_test.dart --update-goldens
/// They are recorded, not asserted: this file is the camera, the comparison is
/// a person looking at two pictures.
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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await iconLoader.load();
  }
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

/// 'before' or 'after': which side of the change is being recorded. Pass it with
///   flutter test tool/visual_baseline_test.dart --update-goldens --dart-define=BASELINE_FILE=after
const _file = String.fromEnvironment('BASELINE_FILE', defaultValue: 'before');

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(
    WidgetTester tester,
    String name,
    String file,
    Widget screen, {
    Size physical = const Size(672, 1456),
    Locale? locale,
  }) async {
    tester.view.physicalSize = physical;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: screen,
    ));
    // A bundled picture has no bytes until it is decoded, and a frame captured
    // before that shows a hole where the coach's photo is. The golden harness
    // does this too; without it the baseline was a screen with no photo.
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage(
          (element.widget as Image).image,
          element,
          onError: (Object _, StackTrace? __) {},
        );
      }
    });
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/visual-baseline/$name/$file.png'),
    );
  }

  // The same widget, the same fixture and the same viewport the goldens use, so
  // the two can be read side by side.
  testWidgets('exercise detail', (tester) async {
    await shoot(
        tester,
        'exercise-detail',
        _file,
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
        ));
  });

  testWidgets('coach profile', (tester) async {
    await shoot(tester, 'coach-profile', _file, const CoachProfileScreen());
  });

  testWidgets('home', (tester) async {
    await shoot(tester, 'home', _file, const HomeScreen());
  });

  // The same two tiers the golden uses, so the two pictures can be read side by
  // side.
  testWidgets('membership detail', (tester) async {
    await shoot(
      tester,
      'membership-detail',
      _file,
      const MembershipDetailScreen(
        coachName: 'Ahmed Khaled',
        plans: [
          MembershipPlan(
            id: 'demo-pro',
            coachId: 'demo-coach',
            name: 'Pro',
            priceMinor: 129900,
            intervalMonths: 3,
            description: 'Program plus a monthly review.',
            sessionsPerMonth: 4,
            features: ['Everything in Basic', 'Monthly check-in with your coach'],
          ),
          MembershipPlan(
            id: 'demo-basic',
            coachId: 'demo-coach',
            name: 'Basic',
            priceMinor: 45000,
            intervalMonths: 1,
            sessionsPerMonth: 4,
            features: ['4 sessions', 'Weekly follow-up'],
          ),
        ],
        demo: true,
      ),
    );
  });

  // The screens that carry the demo badge. Recorded before the badge comes off
  // and after, so the only difference on the page is the badge itself.
  testWidgets('meal log', (tester) async {
    await shoot(tester, 'meal-log', _file, const MealLogScreen());
  });

  testWidgets('meal check in', (tester) async {
    await shoot(
        tester, 'meal-check-in', _file,
        const MealCheckInScreen(coachName: 'Ahmed Khaled'));
  });

  testWidgets('workout builder', (tester) async {
    await shoot(tester, 'workout-builder', _file, const WorkoutBuilderScreen());
  });

  testWidgets('notifications', (tester) async {
    await shoot(tester, 'notifications', _file, const NotificationsScreen());
  });

  testWidgets('form check', (tester) async {
    await shoot(tester, 'form-check', _file, const FormCheckScreen());
  });

  testWidgets('progress', (tester) async {
    await shoot(tester, 'progress', _file, const ProgressScreen());
  });

  testWidgets('chat', (tester) async {
    await shoot(tester, 'chat', _file,
        const ChatScreen(coachName: 'Ahmed Khaled'));
  });
}
