// PREVIEW ONLY - nothing in lib/ is changed by this file.
//
// The solo flow Mahmoud asked about: a client with no coach builds his own
// workout (pick from the catalogue, write the sets, reps and weight, save), and
// the saved workout opens as the same plan screen a coach's plan uses.
//
//   cd backend && node dist/index.js &
//   flutter test --no-pub tool/self_plan_preview_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/features/catalogue/data/datasources/api_catalogue_data_source.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import '../lib/features/workouts/domain/entities/workout_detail.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/widgets/exercise_title.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'workout_detail_harness.dart';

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

class _Pick {
  const _Pick(this.exercise, this.sets, this.reps, this.kg);
  final CatalogueExercise exercise;
  final int sets;
  final String reps;
  final String kg;
}

/// The builder as I would build it. Preview only.
class SelfPlanBuilderPreview extends StatelessWidget {
  const SelfPlanBuilderPreview({super.key, required this.picks});

  final List<_Pick> picks;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                children: [
                  _pill(l.workoutPlanLabel),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Icon(Icons.chevron_left,
                            size: 26, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('PUSH DAY',
                                style: AppTypography.heroTitle.copyWith(
                                    fontSize: 34,
                                    height: 1.0,
                                    letterSpacing: -0.5)),
                            const SizedBox(height: 6),
                            Text('Your own workout · 4 exercises',
                                style: AppTypography.subtitle.copyWith(
                                    fontSize: 13.5,
                                    color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < picks.length; i++) ...[
                          _row(picks[i]),
                          if (i != picks.length - 1)
                            const Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.hairline),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // The way in to the catalogue: the same picker the coach's
                  // builder uses.
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.red, width: 1.2),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.add_rounded,
                            size: 20, color: AppColors.red),
                        const SizedBox(width: 10),
                        Text('Add exercise from the catalogue',
                            style: AppTypography.label
                                .copyWith(fontSize: 13, color: AppColors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: SizedBox(
                height: 54,
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.red,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {},
                  child: Text('Save workout',
                      style: AppTypography.title
                          .copyWith(fontSize: 17, color: Colors.white)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(_Pick pick) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 46,
                  height: 46,
                  color: AppColors.surfaceAlt,
                  child: pick.exercise.mediaUrl == null
                      ? const Icon(Icons.fitness_center_rounded,
                          size: 18, color: AppColors.textDim)
                      : Image.network(pick.exercise.mediaUrl!,
                          fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ScriptText(displayExerciseName(pick.exercise.name),
                    softWrap: true,
                    style: AppTypography.title
                        .copyWith(fontSize: 15.5, height: 1.2)),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.close_rounded,
                  size: 18, color: AppColors.textDim),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _field('SETS', pick.sets.toString()),
              const SizedBox(width: 8),
              _field('REPS', pick.reps),
              const SizedBox(width: 8),
              _field('KG', pick.kg),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Text(label,
                style: AppTypography.caption
                    .copyWith(fontSize: 10, color: AppColors.textDim)),
            const Spacer(),
            Text(value, style: AppTypography.title.copyWith(fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Text(label,
            style: AppTypography.label.copyWith(
                fontSize: 10.5,
                color: AppColors.textSecondary,
                letterSpacing: 0.4)),
      );
}

/// The plan screen, fed the client's own workout: no coach on it.
class _SelfSource extends ApiWorkoutDetailSource {
  _SelfSource(super.api, this.detail);
  final WorkoutDetail detail;

  @override
  Future<WorkoutDetail> load(String assignmentId) async => detail;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the solo flow: build it, then train it', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    late List<_Pick> picks;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/demo_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      final catalogue = ApiCatalogueDataSource(CachedApiClient(api));
      const wanted = <String, (int, String, String)>{
        '6b0700a2-0675-5a1e-b1f7-36a4935a5839': (4, '10', '40'),
        'e0a81442-1d59-58b3-ae4f-b6e90676c487': (3, '12', '—'),
        '35fb0326-e268-53e2-8e98-96e3a7ce8957': (4, '12', '25'),
        '1e39dd7a-c79b-5048-aa9a-46cc15a6925a': (3, '15', '—'),
      };
      picks = [];
      for (final entry in wanted.entries) {
        final exercise = await catalogue.byId(entry.key);
        if (exercise == null) continue;
        picks.add(
            _Pick(exercise, entry.value.$1, entry.value.$2, entry.value.$3));
      }
    });
    expect(picks.length, 4);

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Future<void> shoot(String name, Widget home) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: home,
        ));
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(MaterialApp));
        for (final pick in picks) {
          final url = pick.exercise.mediaUrl;
          if (url == null) continue;
          try {
            await precacheImage(NetworkImage(url), context);
          } catch (_) {}
        }
        await tester.pumpAndSettle();
      });
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    }

    await shoot('pv-self-builder', SelfPlanBuilderPreview(picks: picks));

    // The saved workout, opened on the plan screen a coach's plan uses. There
    // is no coach, so there is no coach line.
    final detail = WorkoutDetail(
      assignmentId: 'self',
      title: 'PUSH DAY',
      coachName: null,
      exercises: [
        for (final pick in picks)
          DetailExercise(
            id: pick.exercise.id,
            name: pick.exercise.name,
            sets: pick.sets,
            reps: pick.reps,
            targetMuscle: pick.exercise.targetMuscle,
            bodyPart: pick.exercise.bodyPart,
            mediaUrl: pick.exercise.mediaUrl,
            mediaClipUrl: pick.exercise.mediaClipUrl,
            targetWeightKg: double.tryParse(pick.kg),
          ),
      ],
    );
    final controller =
        workoutDetailFor(_SelfSource(api, detail), 'self');
    await tester.runAsync(() async => controller.load());
    await shoot(
      'pv-self-plan',
      WorkoutDetailScreen(assignmentId: 'self', controller: controller),
    );
  });
}
