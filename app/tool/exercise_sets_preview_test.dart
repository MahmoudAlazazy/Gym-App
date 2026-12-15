// PREVIEW ONLY — nothing in lib/ changes.
//
// The exercise page as he described it: the video on top, and directly under it
// the coach's prescribed sets, each with its reps, its weight, a tick and a
// skip. Below that the page carries on as it ships: muscle map, then the steps.
//
//   flutter test tool/exercise_sets_preview_test.dart --update-goldens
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
import 'package:gym_app/features/catalogue/data/datasources/api_catalogue_data_source.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/workouts/presentation/widgets/muscle_map_body.dart';
import 'package:gym_app/features/workouts/presentation/widgets/muscle_slug_mapper.dart';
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
  final iconFile =
      File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

/// The proposed page. Preview only: it draws the design, the app keeps its own
/// screen until he approves this.
class ExerciseSetsPreview extends StatefulWidget {
  const ExerciseSetsPreview({
    super.key,
    required this.exercise,
    required this.sets,
    required this.reps,
    required this.weightKg,
  });

  final CatalogueExercise exercise;
  final int sets;
  final int reps;
  final double weightKg;

  @override
  State<ExerciseSetsPreview> createState() => _ExerciseSetsPreviewState();
}

class _ExerciseSetsPreviewState extends State<ExerciseSetsPreview> {
  final Map<int, String> _state = {};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = widget.exercise;
    final slugs = muscleSlugs(e.muscleWords);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // The video area: the still is the frame the clip starts on.
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (e.mediaUrl != null)
                      Image.network(e.mediaUrl!, fit: BoxFit.cover)
                    else
                      const ColoredBox(color: AppColors.surface),
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xCC000000),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.close_fullscreen, size: 13, color: Colors.white),
                            const SizedBox(width: 6),
                            Text(l.minimize,
                                style: AppTypography.label
                                    .copyWith(fontSize: 11, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(e.displayName(arabic: true),
                style: AppTypography.title.copyWith(fontSize: 19, letterSpacing: -0.3)),
            const SizedBox(height: 10),

            // The coach's prescription, directly under the video: one row per
            // set with its reps, its weight, a tick and a skip.
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${widget.sets} مجموعات · ${widget.reps} تكرار · ${_weight(widget.weightKg)} كجم',
                            style: AppTypography.sectionTitle.copyWith(fontSize: 13.5),
                          ),
                        ),
                        Text(l.restBetweenSets(90),
                            style: AppTypography.caption
                                .copyWith(fontSize: 11, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  const Divider(height: 1, thickness: 1, color: AppColors.hairline),
                  for (var i = 1; i <= widget.sets; i++) _setRow(context, i),
                ],
              ),
            ),

            if (slugs.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(l.musclesWorked, style: AppTypography.sectionTitle.copyWith(fontSize: 14)),
              const SizedBox(height: 10),
              SizedBox(
                height: 180,
                child: MuscleMapBody(
                  side: 'front',
                  primary: slugs,
                  secondary: const {},
                  height: 180,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(l.howToDoIt, style: AppTypography.sectionTitle.copyWith(fontSize: 14)),
            const SizedBox(height: 10),
            for (var i = 0; i < e.instructionsFor(arabic: true).length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${i + 1}  ',
                        style: AppTypography.title.copyWith(fontSize: 13, color: AppColors.red)),
                    Expanded(
                      child: Text(e.instructionsFor(arabic: true)[i],
                          style: AppTypography.bodyText.copyWith(fontSize: 13.5, height: 1.5)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 40, not 40.0: a whole weight reads as a whole number.
  String _weight(double kg) =>
      kg == kg.roundToDouble() ? kg.toStringAsFixed(0) : kg.toStringAsFixed(1);

  /// One set, drawn in the same anatomy as an exercise row on the plan day:
  /// a square on the leading edge, the bold line, the grey line under it, the
  /// circle, and the same round red button on the trailing edge.
  Widget _setRow(BuildContext context, int number) {
    final state = _state[number];
    final done = state == 'done';
    final skipped = state == 'skip';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          // The square where a plan row carries the exercise still: the set's
          // number, so the row keeps the same silhouette.
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: done ? AppColors.red : AppColors.hairline),
            ),
            child: Text('$number',
                style: AppTypography.title.copyWith(
                    fontSize: 18, color: skipped ? AppColors.textDim : Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('المجموعة $number',
                    style: AppTypography.title.copyWith(
                        fontSize: 16,
                        color: skipped ? AppColors.textDim : Colors.white,
                        decoration: skipped ? TextDecoration.lineThrough : null)),
                const SizedBox(height: 4),
                Text(
                  '${widget.reps} تكرار · ${_weight(widget.weightKg)} كجم',
                  style: AppTypography.caption.copyWith(
                      fontSize: 11.5,
                      letterSpacing: 0.6,
                      color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => setState(() => _state[number] = done ? '' : 'done'),
            child: Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              size: 24,
              color: done ? AppColors.red : AppColors.textDim,
            ),
          ),
          const SizedBox(width: 10),
          // The same round red button the plan row carries; here it skips the
          // set instead of opening the demo.
          GestureDetector(
            onTap: () => setState(() => _state[number] = skipped ? '' : 'skip'),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: skipped ? AppColors.surfaceRaised : AppColors.red,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.skip_next_rounded,
                  size: 24, color: skipped ? AppColors.textDim : Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the exercise page with the coach sets under the video', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    late CatalogueExercise exercise;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/progress_token.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      final source = ApiCatalogueDataSource(CachedApiClient(api));
      final found = await source.browse(query: 'bench press', limit: 50);
      final hit = found.firstWhere((e) => e.name.toLowerCase() == 'barbell bench press',
          orElse: () => found.first);
      exercise = await source.byId(hit.id) ?? hit;
    });

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final page = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: ExerciseSetsPreview(
        exercise: exercise,
        sets: 4,
        reps: 10,
        weightKg: 40,
      ),
    );
    await tester.runAsync(() async {
      await tester.pumpWidget(page);
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(MaterialApp));
      if (exercise.mediaUrl != null) {
        await precacheImage(NetworkImage(exercise.mediaUrl!), context);
      }
      await tester.pumpAndSettle();
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pv-exercise-sets.png'),
    );
    debugPrint('captured ${exercise.name}');
    await tester.pump(const Duration(seconds: 25));
  });
}
