// The water card under the weekly progress, as a preview for approval: two
// stills, one per language, frozen while the fourth glass is filling, and a
// frame sequence for the motion.
//
//   flutter test --no-pub tool/water_preview_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/constants/coach_defaults.dart';
import 'package:gym_app/features/home/data/api_water_repository.dart';
import 'package:gym_app/features/home/domain/water_day.dart';
import 'package:gym_app/features/home/presentation/widgets/water_tracker.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_cubit.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:gym_app/features/home/domain/repositories/water_repository.dart';
import 'package:gym_app/features/home/domain/usecases/water_usecases.dart';
import 'package:gym_app/features/home/presentation/water_cubit.dart';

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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

/// A client with a coach and a week behind him, so the card sits where it will
/// really sit: under the donut and the streak.
class _Home implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) async =>
      const HomeOverview(
        firstName: 'Mahmoud',
        coach: CoachSummary(
            id: 'coach-1', name: 'Ahmed Shawky', headline: 'Strength & Muscle'),
        today: TodayWorkout(
          assignmentId: 'a1',
          workoutId: 'w1',
          title: 'Upper Body — Strength',
          durationMinutes: 60,
          exerciseCount: 6,
        ),
        progress: WeeklyProgress(
            completedDays: 3, targetDays: 4, streakDays: 12, caloriesKcal: 420),
      );
}

/// Stands in for the API: three cups already drunk, and it keeps whatever is
/// written to it, so the capture is of the card's own read and write path.
class _Water implements ApiWaterRepository {
  _Water(this.cups);
  int cups;

  @override
  Future<WaterDay> read() async =>
      WaterDay(day: '2026-12-16', cups: cups, goal: 8);

  @override
  Future<WaterDay> setCups(int value) async {
    cups = value;
    return WaterDay(day: '2026-12-16', cups: value, goal: 8);
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('the water card under the weekly progress', (tester) async {
    tester.view.physicalSize = const Size(672, 1800);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final controller = HomeCubit(LoadHomeOverview(_Home()));
    await tester.runAsync(controller.load);

    Future<_Water> mount(String locale, _Water water) async {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: KeyedSubtree(
            key: ValueKey('water-$locale'),
            child: HomeScreen(
              controller: controller,
              showTabBar: false,
              waterController: _cubit(water),
            )),
      ));
      await tester.pumpAndSettle();
      // The bundled artwork decodes off the frame: without this the first
      // capture of a run shows the coach card empty and the second one filled.
      await tester.runAsync(() async {
        final anchor = tester.element(find.byType(MaterialApp));
        await precacheImage(CoachDefaults.defaultPhoto, anchor);
      });
      await tester.pump();
      return water;
    }

    for (final locale in ['ar', 'en']) {
      final water = _Water(3);
      await mount(locale, water);
      // The fourth glass, tapped the way he taps it.
      await tester.tap(find.byType(WaterCup).at(3));
      // A third of the way through the 820 ms pour: the stream is still
      // running and the glass is half full, which is the frame worth judging.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 430));
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-water-$locale.png'));
      await tester.pumpAndSettle();
    }

    // The motion itself, frame by frame: 25 frames over the pour, cropped to
    // the card by the caller when the video is cut.
    await mount('en', _Water(3));
    await tester.tap(find.byType(WaterCup).at(3));
    await tester.pump();
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 34));
      await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
              'goldens/water-frame-${i.toString().padLeft(2, '0')}.png'));
    }
    await tester.pumpAndSettle();
  });
}

/// The card's cubit over a fake, so a capture exercises the same path the app
/// has: use cases on top of the repository.
WaterCubit _cubit(WaterRepository repository) => WaterCubit(
      read: ReadWaterDay(repository),
      setCups: SetWaterCups(repository),
    );
