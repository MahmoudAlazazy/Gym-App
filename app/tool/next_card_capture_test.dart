// The Next up card as it now ships: the session's own numbers and muscles on the
// card, and the page the card opens when he taps it.
//
//   flutter test --no-pub tool/next_card_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/plan/data/datasources/api_week_plan_data_source.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_cubit.dart';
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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the Next up card carries the session, and opens it',
      (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    final source = ApiWeekPlanDataSource(CachedApiClient(api));
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/prod_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    WeekPlan? week;
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 4 && week == null; attempt++) {
        if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 3));
        week = await source.current(today: DateTime.now());
      }
    });
    expect(week, isNotNull, reason: 'the live week did not load');
    final next = week!.sessions
        .where((s) => !s.done && s.workoutId != null && !s.mine)
        .firstOrNull;
    expect(next, isNotNull, reason: 'the week has no next session to draw');
    expect(next!.muscles, isNotEmpty,
        reason:
            'the card has to name the muscles, so the read has to carry them');
    expect(next.assignmentId, isNotNull,
        reason: 'the card has to open its session');

    for (final locale in const [Locale('ar'), Locale('en')]) {
      final code = locale.languageCode;
      final controller = WeekPlanCubit(LoadWeekPlan(_Fixed(week!)));
      await tester.runAsync(() async {
        await controller.load();
      });
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: YourPlanScreen(
          controller: controller,
          onOpenSession: (session) {
            final detail = WorkoutDetailCubit(
                ApiWorkoutDetailSource(api), session.assignmentId!);
            Navigator.of(tester.element(find.byType(YourPlanScreen))).push(
              MaterialPageRoute<void>(
                builder: (_) => WorkoutDetailScreen(
                  assignmentId: session.assignmentId!,
                  controller: detail,
                  onOpenExercise: (_) async {},
                ),
              ),
            );
          },
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-next-card-$code.png'));

      // The tap the user reported: the card opens that session's page.
      await tester.tap(find.text(next.title ?? ''));
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutDetailScreen), findsOneWidget,
          reason: 'the card did not open the session page');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      // That page, with the session loaded from the server. The read starts
      // inside runAsync, because a request started in the fake clock never lands.
      final detail = WorkoutDetailCubit(
          ApiWorkoutDetailSource(api), next.assignmentId!);
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: WorkoutDetailScreen(
            assignmentId: next.assignmentId!,
            controller: detail,
            onOpenExercise: (_) async {},
          ),
        ));
        await Future<void>.delayed(const Duration(seconds: 4));
        // The stills, fetched here: a widget test cannot pull a network image
        // while it pumps, and a capture of empty squares is a capture that lies.
        final context = tester.element(find.byType(WorkoutDetailScreen));
        final urls = <String>{
          for (final exercise in detail.state.detail?.exercises ?? const <dynamic>[])
            if (exercise.mediaUrl != null) exercise.mediaUrl! as String,
        };
        for (final url in urls) {
          await precacheImage(NetworkImage(url), context);
        }
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('مش قادرين'), findsNothing);
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-next-card-opened-$code.png'));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });
}

/// Hands the screen the plan it already read, so the capture is of the screen.
class _Fixed implements WeekPlanRepository {
  _Fixed(this._plan);
  final WeekPlan _plan;

  @override
  Future<WeekPlan?> current({required DateTime today}) async => _plan;
}
