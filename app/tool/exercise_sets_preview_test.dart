// PREVIEW ONLY — nothing in lib/ changes.
//
// The exercise page with the coach's card under the video, drawn exactly like
// the session screen's own card: the exercise name as the card title, the
// prescription with the progress chip and Skip, then one row per set with its
// kg field and the square check that turns green.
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
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/features/catalogue/data/datasources/api_catalogue_data_source.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/workouts/presentation/widgets/exercise_title.dart';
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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

class _SetState {
  _SetState(this.number, this.weightKg);
  final int number;
  final double weightKg;
  bool done = false;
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
  late final List<_SetState> _rows = [
    for (var i = 1; i <= widget.sets; i++) _SetState(i, widget.weightKg),
  ];
  bool _skipped = false;

  int get _doneSets => _rows.where((r) => r.done).length;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = widget.exercise;
    final slugs = muscleSlugs(e.muscleWords);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final steps = e.instructionsFor(arabic: arabic);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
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
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xCC000000),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.close_fullscreen,
                                      size: 13, color: Colors.white),
                                  const SizedBox(width: 6),
                                  Text(l.minimize,
                                      style: AppTypography.label.copyWith(
                                          fontSize: 11, color: Colors.white)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _card(context, l, e),
                  if (slugs.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(l.musclesWorked,
                        style:
                            AppTypography.sectionTitle.copyWith(fontSize: 14)),
                    const SizedBox(height: 10),
                    _muscleViews(context, l, slugs),
                  ],
                  const SizedBox(height: 20),
                  Text(l.howToDoIt,
                      style: AppTypography.sectionTitle.copyWith(fontSize: 14)),
                  const SizedBox(height: 10),
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${i + 1}  ',
                              style: AppTypography.title.copyWith(
                                  fontSize: 13, color: AppColors.red)),
                          Expanded(
                            child: Text(steps[i],
                                style: AppTypography.bodyText
                                    .copyWith(fontSize: 13.5, height: 1.5)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            // The rest timer and the way out, pinned under the page as the
            // session screen has them.
            _bottomBar(l),
          ],
        ),
      ),
    );
  }

  /// Front, and the back too whenever the exercise works anything on it: the
  /// same rule the shipped page follows, so the back figure comes back as soon
  /// as the back has a muscle lit.
  Widget _muscleViews(
      BuildContext context, AppLocalizations l, Set<String> slugs) {
    final secondary = muscleSlugs(widget.exercise.secondaryMuscles);
    final needsBack = {...slugs, ...secondary}.any(isBackMuscle);
    final views = <Widget>[
      _muscleView('front', l.front, slugs, secondary),
      if (needsBack) _muscleView('back', l.back, slugs, secondary),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < views.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: views[i]),
        ],
      ],
    );
  }

  Widget _muscleView(
      String side, String label, Set<String> primary, Set<String> secondary) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: MuscleMapBody(
              side: side,
              primary: primary,
              secondary: secondary,
              height: 190,
            ),
          ),
          const SizedBox(height: 4),
          ScriptText(label,
              style: AppTypography.caption.copyWith(color: AppColors.textDim)),
        ],
      ),
    );
  }

  Widget _bottomBar(AppLocalizations l) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined,
                    size: 18, color: AppColors.red),
                const SizedBox(width: 10),
                Text(l.restLabel,
                    style: AppTypography.title.copyWith(fontSize: 14)),
                const SizedBox(width: 6),
                Text('1:00', style: AppTypography.title.copyWith(fontSize: 14)),
                const Spacer(),
                Text(l.skipRest,
                    style: AppTypography.label
                        .copyWith(fontSize: 12, color: AppColors.red)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.red,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {},
              child: Text(l.finishWorkout,
                  style: AppTypography.title
                      .copyWith(fontSize: 16, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  /// The session screen's card, unchanged in anatomy: the name, the
  /// prescription with the progress chip and Skip, then a row per set with its
  /// kg field and the square check.
  Widget _card(BuildContext context, AppLocalizations l, CatalogueExercise e) {
    final done = _doneSets == widget.sets;
    final weight = widget.weightKg == widget.weightKg.roundToDouble()
        ? widget.weightKg.round().toString()
        : widget.weightKg.toString();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: done ? const Color(0x332ECC71) : AppColors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(displayExerciseName(e.name),
              maxLines: 2,
              style: AppTypography.label.copyWith(
                  fontSize: 14,
                  color: _skipped ? AppColors.textDim : Colors.white,
                  decoration: _skipped ? TextDecoration.lineThrough : null)),
          const SizedBox(height: 4),
          Row(
            children: [
              Text('${widget.sets} x ${widget.reps} · $weight ${l.kgUnit}',
                  style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
              const SizedBox(width: 8),
              if (!_skipped)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color:
                        done ? const Color(0x242ECC71) : AppColors.surfaceInset,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                        color:
                            done ? AppColors.greenBright : AppColors.hairline),
                  ),
                  child: Text('$_doneSets / ${widget.sets}',
                      style: AppTypography.label.copyWith(
                          fontSize: 10.5,
                          color: done
                              ? AppColors.greenBright
                              : AppColors.textSecondary)),
                ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _skipped = !_skipped),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _skipped
                        ? const Color(0x1F9C9C9E)
                        : AppColors.surfaceInset,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                        color: _skipped
                            ? AppColors.textSecondary
                            : AppColors.hairline),
                  ),
                  child: Text(l.skip,
                      style: AppTypography.label.copyWith(
                          fontSize: 10.5,
                          color: _skipped
                              ? AppColors.textSecondary
                              : AppColors.textDim)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final row in _rows) _setRow(context, l, row),
        ],
      ),
    );
  }

  Widget _setRow(BuildContext context, AppLocalizations l, _SetState row) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(l.setNumber(row.number),
                style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
          ),
          Expanded(
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceInset,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                children: [
                  Text(l.kgUnit,
                      style: AppTypography.subtitle.copyWith(fontSize: 10.5)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextFormField(
                      initialValue: row.weightKg.toStringAsFixed(1),
                      onChanged: (_) {},
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: AppTypography.label.copyWith(fontSize: 13),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: l.weightHint,
                        hintStyle:
                            AppTypography.subtitle.copyWith(fontSize: 11.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => setState(() => row.done = !row.done),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color:
                    row.done ? const Color(0x242ECC71) : AppColors.surfaceInset,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color:
                        row.done ? AppColors.greenBright : AppColors.hairline),
              ),
              child: Icon(Icons.check,
                  size: 16,
                  color: row.done ? AppColors.greenBright : AppColors.textDim),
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

  testWidgets('the exercise page with the coach card under the video',
      (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    late CatalogueExercise exercise;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken:
              File('/tmp/progress_token.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      final source = ApiCatalogueDataSource(CachedApiClient(api));
      final found = await source.browse(query: 'bench press', limit: 50);
      final hit = found.firstWhere(
          (e) => e.name.toLowerCase() == 'barbell bench press',
          orElse: () => found.first);
      exercise = await source.byId(hit.id) ?? hit;
    });

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final page = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('en'),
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
