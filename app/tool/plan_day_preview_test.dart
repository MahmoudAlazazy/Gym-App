// PREVIEW ONLY — not wired into the app, nothing in lib/ is changed.
//
// The plan day screen as the reference screenshot has it, drawn with real rows
// from the imported catalogue: each exercise's own still, its name, its
// prescription and a red play button, a tick per exercise, and Start workout
// pinned at the bottom.
//
//   flutter test tool/plan_day_preview_test.dart --update-goldens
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
import 'package:gym_app/l10n/generated/app_localizations.dart';

class _Row {
  const _Row(this.exercise, this.sets, this.reps);
  final CatalogueExercise exercise;
  final int sets;
  final int reps;
}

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

/// The proposed screen. Preview only: it draws the design, it does not replace
/// the shipped plan screen, and its tick is local to the preview.
class PlanDayPreview extends StatefulWidget {
  const PlanDayPreview(
      {super.key, required this.rows, required this.coachName});

  final List<_Row> rows;
  final String coachName;

  @override
  State<PlanDayPreview> createState() => _PlanDayPreviewState();
}

class _PlanDayPreviewState extends State<PlanDayPreview> {
  final Set<int> _done = {};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The pills are the day's own body parts, from the rows' catalogue data.
    final muscles = <String>{};
    for (final row in widget.rows) {
      final part = row.exercise.bodyPart;
      if (part.isNotEmpty) muscles.add(part);
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                children: [
                  _pill(l.workoutPlanLabel),
                  const SizedBox(height: 26),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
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
                            Text('Coach: ${widget.coachName}',
                                style: AppTypography.subtitle.copyWith(
                                    fontSize: 13.5,
                                    color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final muscle in muscles.take(4))
                        _outline(_title(muscle)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: widget.rows.isEmpty ||
                              widget.rows.first.exercise.mediaUrl == null
                          ? const ColoredBox(color: AppColors.surface)
                          : Image.network(widget.rows.first.exercise.mediaUrl!,
                              fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < widget.rows.length; i++) ...[
                          _row(context, i),
                          if (i != widget.rows.length - 1)
                            const Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.hairline),
                        ],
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
                  child: Text(l.startWorkout,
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

  Widget _row(BuildContext context, int index) {
    final row = widget.rows[index];
    final done = _done.contains(index);
    return InkWell(
      onTap: () =>
          setState(() => done ? _done.remove(index) : _done.add(index)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 54,
                height: 54,
                color: AppColors.surfaceAlt,
                child: row.exercise.mediaUrl == null
                    ? const Icon(Icons.fitness_center_rounded,
                        size: 20, color: AppColors.textDim)
                    : Image.network(row.exercise.mediaUrl!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_title(row.exercise.name),
                      softWrap: true,
                      style: AppTypography.title.copyWith(
                          fontSize: 16,
                          color: done ? AppColors.textDim : Colors.white,
                          decoration:
                              done ? TextDecoration.lineThrough : null)),
                  const SizedBox(height: 4),
                  Text('${row.sets} SETS X ${row.reps} REPS',
                      style: AppTypography.caption.copyWith(
                          fontSize: 11.5,
                          letterSpacing: 0.6,
                          color: AppColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // The tick he asked for: each exercise marked done on the plan.
            Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              size: 24,
              color: done ? AppColors.red : AppColors.textDim,
            ),
            const SizedBox(width: 10),
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                  color: AppColors.red, shape: BoxShape.circle),
              child: const Icon(Icons.play_arrow_rounded,
                  size: 26, color: Colors.white),
            ),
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

  Widget _outline(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.red, width: 1.2),
        ),
        child: Text(label,
            style: AppTypography.label
                .copyWith(fontSize: 12, color: AppColors.red)),
      );

  String _title(String raw) {
    final words = raw.trim().split(RegExp(r'\s+'));
    return [
      for (final w in words)
        if (w.isNotEmpty) w[0].toUpperCase() + w.substring(1),
    ].join(' ');
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the plan day screen as the reference has it', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    late List<_Row> rows;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken:
              File('/tmp/progress_token.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      final source = ApiCatalogueDataSource(CachedApiClient(api));
      Future<CatalogueExercise?> find(String name) async {
        // Search the API by the first word, then match the rest of the name
        // locally: the search is a substring match, the row we want is exact.
        final found =
            await source.browse(query: name.split(' ').first, limit: 50);
        if (found.isEmpty) return null;
        for (final e in found) {
          if (e.name.toLowerCase() == name && e.mediaUrl != null) return e;
        }
        for (final e in found) {
          if (e.name.toLowerCase().contains(name) && e.mediaUrl != null)
            return e;
        }
        return null;
      }

      // Each plan row is a catalogue id. The row the screen draws is fetched by
      // that id, which is the same call the shipped plan screen makes.
      final wanted = <String, (int, int)>{
        'barbell bench press': (4, 10),
        'incline dumbbell press': (4, 10),
        'barbell shoulder press': (3, 12),
        'triceps pushdown': (4, 12),
      };
      final picked = <_Row>[];
      for (final entry in wanted.entries) {
        final hit = await find(entry.key);
        if (hit == null) continue;
        final byId = await source.byId(hit.id);
        picked.add(_Row(byId ?? hit, entry.value.$1, entry.value.$2));
      }
      // The day always has four rows: if the catalogue words a name differently,
      // the rest of the day fills from the catalogue itself rather than a blank.
      if (picked.length < 4) {
        final used = picked.map((r) => r.exercise.id).toSet();
        // A push day is chest, shoulders and triceps: fill from those parts, not
        // from whatever the catalogue lists first.
        for (final part in ['chest', 'shoulders', 'upper arms']) {
          if (picked.length >= 4) break;
          final filler = await source.browse(bodyPart: part, limit: 10);
          for (final e in filler) {
            if (picked.length >= 4) break;
            if (used.contains(e.id) || e.mediaUrl == null) continue;
            picked.add(_Row(e, 3, 12));
          }
        }
      }
      rows = picked;
    });

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final page = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: PlanDayPreview(rows: rows, coachName: 'Ahmed Khaled'),
    );
    await tester.runAsync(() async {
      await tester.pumpWidget(page);
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(MaterialApp));
      for (final row in rows) {
        final url = row.exercise.mediaUrl;
        if (url != null) {
          try {
            await precacheImage(NetworkImage(url), context);
          } catch (_) {}
        }
      }
      await tester.pumpAndSettle();
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pv-plan-day.png'),
    );
    debugPrint('rows=${rows.length} first=${rows.first.exercise.name}');
    await tester.pump(const Duration(seconds: 25));
  });
}
