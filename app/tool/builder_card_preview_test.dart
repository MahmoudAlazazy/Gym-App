// PREVIEW ONLY - nothing in lib/ is changed by this file.
//
// The exercise card in the shape Mahmoud sent, drawn with our own catalogue rows
// and our own values: the still and the name, the prescription as sets x reps,
// a rest stepper, then a table with one row per set (set number, previous, the
// rep range in two boxes, the kg box, the tick), add a set under it, and the
// builder's header with the workout name, a running timer and finish.
//
//   cd backend && node dist/index.js &
//   flutter test --no-pub tool/builder_card_preview_test.dart --update-goldens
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

class _Card {
  const _Card(
      this.exercise, this.sets, this.repLow, this.repHigh, this.rest, this.kg);
  final CatalogueExercise exercise;
  final int sets;
  final int repLow;
  final int repHigh;
  final String rest;
  final String? kg;
}

/// The builder in the reference's shape. Preview only.
class BuilderCardPreview extends StatelessWidget {
  const BuilderCardPreview({
    super.key,
    required this.cards,
    required this.arabic,
    required this.workoutName,
  });

  final List<_Card> cards;
  final bool arabic;
  final String workoutName;

  String t(String ar, String en) => arabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            const Divider(height: 1, thickness: 1, color: AppColors.hairline),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 132),
                children: [
                  for (final card in cards) ...[
                    _exerciseCard(card),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.red, width: 1.4),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_rounded,
                        size: 20, color: AppColors.red),
                    const SizedBox(width: 8),
                    Text(t('إضافة تمرينة', 'Add an exercise'),
                        style: AppTypography.label
                            .copyWith(fontSize: 14, color: AppColors.red)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.red,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(t('إنهاء', 'Finish'),
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: Colors.white)),
          ),
          const SizedBox(width: 14),
          const Icon(Icons.timer_outlined,
              size: 20, color: AppColors.textSecondary),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Text(workoutName,
                      style: AppTypography.title.copyWith(fontSize: 19)),
                  const SizedBox(width: 6),
                  const Icon(Icons.keyboard_arrow_down_rounded,
                      size: 20, color: Colors.white),
                ],
              ),
              Text('00:28',
                  style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.5)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _exerciseCard(_Card card) {
    final name = arabic && (card.exercise.nameAr?.trim().isNotEmpty ?? false)
        ? card.exercise.nameAr!.trim()
        : displayExerciseName(card.exercise.name);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 46,
                  height: 46,
                  color: Colors.white,
                  child: card.exercise.mediaUrl == null
                      ? const Icon(Icons.fitness_center_rounded,
                          size: 18, color: AppColors.textDim)
                      : Image.network(card.exercise.mediaUrl!,
                          fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: arabic
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    ScriptText(name,
                        textAlign: arabic ? TextAlign.right : TextAlign.left,
                        style: AppTypography.title
                            .copyWith(fontSize: 16, height: 1.2)),
                    const SizedBox(height: 6),
                    _prescription(card),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child:
                    Icon(Icons.more_horiz, size: 20, color: AppColors.textDim),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _restRow(card),
          const SizedBox(height: 8),
          _tableHeader(),
          for (var i = 1; i <= card.sets; i++) _setRow(i, card),
          const SizedBox(height: 2),
          TextButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.add_rounded,
                size: 16, color: AppColors.textSecondary),
            label: Text(t('إضافة مجموعة', 'Add a set'),
                style: AppTypography.label
                    .copyWith(fontSize: 12, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  /// How many sets and how many reps, spelled out rather than implied: a label
  /// in small dim type and the number beside it, twice.
  Widget _prescription(_Card card) {
    return Row(
      mainAxisAlignment:
          arabic ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        _fact(t('مجموعات', 'Sets'), '${card.sets}'),
        const SizedBox(width: 8),
        _fact(
            t('تكرارات', 'Reps'),
            arabic
                ? '${card.repHigh}–${card.repLow}'
                : '${card.repLow}–${card.repHigh}'),
      ],
    );
  }

  Widget _fact(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Text(label,
                style: AppTypography.caption
                    .copyWith(fontSize: 11, color: AppColors.textDim)),
            const SizedBox(width: 6),
            Text(value, style: AppTypography.title.copyWith(fontSize: 15)),
          ],
        ),
      );

  Widget _restRow(_Card card) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 15, color: AppColors.red),
          const SizedBox(width: 6),
          Text(t('راحة', 'Rest'),
              style: AppTypography.label
                  .copyWith(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(width: 12),
          _step(Icons.remove_rounded),
          Container(
            width: 62,
            alignment: Alignment.center,
            child: Text(card.rest,
                style: AppTypography.title.copyWith(fontSize: 14)),
          ),
          _step(Icons.add_rounded),
        ],
      ),
    );
  }

  Widget _step(IconData icon) => Container(
        width: 30,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: Colors.white),
      );

  Widget _tableHeader() {
    final style = AppTypography.caption
        .copyWith(fontSize: 10.5, color: AppColors.textDim);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 2),
      child: Row(
        children: [
          SizedBox(
              width: 58,
              child: Text(t('المجموعة', 'Set'),
                  style: style.copyWith(fontSize: 9.5),
                  textAlign: TextAlign.center)),
          const SizedBox(width: 6),
          Expanded(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(t('السابق', 'Previous'), style: style),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(t('مدى', 'Range'), style: style),
                  const SizedBox(width: 3),
                  const Icon(Icons.swap_horiz_rounded,
                      size: 11, color: AppColors.red),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(t('كغ', 'KG'), style: style),
                  const SizedBox(width: 3),
                  const Icon(Icons.unfold_more_rounded,
                      size: 11, color: AppColors.red),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _setRow(int index, _Card card) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Text('$index',
                textAlign: TextAlign.center,
                style: AppTypography.title
                    .copyWith(fontSize: 14, color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 6),
          // Previous: what he lifted for this set last time. Our API cannot
          // answer it yet, which is why it is a dash here.
          Expanded(
            flex: 2,
            child: Text('-',
                textAlign: TextAlign.center,
                style: AppTypography.title
                    .copyWith(fontSize: 14, color: AppColors.textDim)),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Expanded(child: _box('${card.repHigh}')),
                const SizedBox(width: 4),
                Expanded(child: _box('${card.repLow}')),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 3,
            child: _box(card.kg ?? '',
                alignEnd: true, trailing: Icons.unfold_more_rounded),
          ),
          const SizedBox(width: 5),
          _check(),
        ],
      ),
    );
  }

  Widget _box(String value, {bool alignEnd = false, IconData? trailing}) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.hairline),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: alignEnd
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.center,
          children: [
            if (trailing != null && !alignEnd)
              Icon(trailing, size: 11, color: AppColors.textDim),
            Text(value,
                style: AppTypography.title.copyWith(
                    fontSize: 18,
                    color: value.isEmpty ? AppColors.textDim : Colors.white)),
            if (trailing != null && alignEnd)
              Icon(trailing, size: 12, color: AppColors.textDim),
          ],
        ),
      ),
    );
  }

  Widget _check() => Container(
        width: 40,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.hairline),
        ),
        child:
            const Icon(Icons.check_rounded, size: 19, color: AppColors.textDim),
      );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the exercise card in his shape, client builder and coach editor',
      (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    late List<_Card> cards;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/demo_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      final catalogue = ApiCatalogueDataSource(CachedApiClient(api));
      cards = [];
      // Our own catalogue rows and our own prescriptions.
      final bench =
          await catalogue.byId('6b0700a2-0675-5a1e-b1f7-36a4935a5839');
      if (bench != null) {
        cards.add(_Card(bench, 4, 6, 8, '2:00', '40'));
      }
      final shoulder =
          await catalogue.byId('e0a81442-1d59-58b3-ae4f-b6e90676c487');
      if (shoulder != null) {
        cards.add(_Card(shoulder, 3, 8, 12, '1:30', null));
      }
    });
    expect(cards.length, 2);

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Future<void> shoot(String name, Widget home, Locale locale) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: home,
        ));
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(MaterialApp));
        for (final card in cards) {
          final url = card.exercise.mediaUrl;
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

    await shoot(
      'pv-builder-card-ar',
      BuilderCardPreview(cards: cards, arabic: true, workoutName: 'دفع'),
      const Locale('ar'),
    );
    await shoot(
      'pv-builder-card-en',
      BuilderCardPreview(cards: cards, arabic: false, workoutName: 'PUSH'),
      const Locale('en'),
    );
  });
}
