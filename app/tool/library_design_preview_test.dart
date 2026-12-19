// Three directions for the exercise library and three for the weekly schedule,
// rendered from the real catalogue: the names and the stills come from
// catalogue/catalogue, and the colours and type are FIT CLUB's own tokens.
//
//   flutter test tool/library_design_preview_test.dart --update-goldens
//
// The PNGs land in goldens/design-*.png.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

const String _catalogue = '../catalogue/catalogue';

class Exercise {
  const Exercise(this.name, this.bodyPart, this.equipment, this.id);
  final String name;
  final String bodyPart;
  final String equipment;
  final String id;
}

const List<Exercise> _all = [
  Exercise('barbell bench press', 'chest', 'barbell', '0025'),
  Exercise('push up (one arm on stability ball)', 'chest', 'stability ball', '0657'),
  Exercise('3/4 sit-up', 'waist', 'body weight', '0001'),
  Exercise('cable seated row', 'back', 'cable', '0861'),
  Exercise('dumbbell incline press', 'chest', 'dumbbell', '0308'),
  Exercise('barbell deadlift', 'upper legs', 'barbell', '0032'),
  Exercise('lat pulldown', 'back', 'cable', '0234'),
  Exercise('kettlebell swing', 'upper legs', 'kettlebell', '0549'),
];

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
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
}

Map<String, Uint8List> _stills = {};

/// Decoded stills, by exercise id. A widget test cannot decode an image while
/// the fake clock is running, so they are decoded once inside runAsync.
final Map<String, ui.Image> _images = {};

Future<void> _decodeStills(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final entry in _stills.entries) {
      if (_images.containsKey(entry.key)) continue;
      final codec = await ui.instantiateImageCodec(entry.value);
      final frame = await codec.getNextFrame();
      _images[entry.key] = frame.image;
    }
  });
}

Future<void> _shoot(WidgetTester tester, String name, Widget Function() build) async {
  await _decodeStills(tester);
  final child = build();
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme().apply(
        fontFamily: 'Cairo',
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
    ),
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Directionality(textDirection: TextDirection.rtl, child: child),
  ));
  await tester.pumpAndSettle();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

Widget _still(String id, {double? size, BoxFit fit = BoxFit.cover}) {
  final image = _images[id];
  if (image == null) {
    return Container(width: size, height: size, color: AppColors.surfaceAlt);
  }
  return RawImage(image: image, width: size, height: size, fit: fit);
}

Widget _header(String title, {String? action}) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 12),
      child: Row(
        children: [
          Expanded(
            child: ScriptText(title,
                style: AppTypography.screenTitle.copyWith(fontSize: 24)),
          ),
          if (action != null)
            ScriptText(action,
                style: AppTypography.label
                    .copyWith(fontSize: 12, color: AppColors.red)),
        ],
      ),
    );

Widget _chip(String text, {bool on = false}) => Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: on ? AppColors.red : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: on ? AppColors.red : AppColors.hairline),
      ),
      child: ScriptText(text,
          style: AppTypography.label.copyWith(
              fontSize: 12,
              color: on ? Colors.white : AppColors.textSecondary)),
    );

// ---------------------------------------------------------------- library A
// Grid of cards: the still is the card, the name sits under it, the muscle is
// the red tag.
Widget _libraryA() => Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header('مكتبة التمارين', action: '6,554 تمرين'),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _chip('الكل', on: true),
                _chip('الصدر'),
                _chip('الظهر'),
                _chip('الفخذ'),
                _chip('الوسط'),
              ]),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: GridView.count(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.86,
                children: [
                  for (final e in _all.take(6))
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: SizedBox(
                                width: double.infinity, child: _still(e.id)),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ScriptText(e.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.label
                                        .copyWith(fontSize: 12.5)),
                                const SizedBox(height: 4),
                                Row(children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.redGlow,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: ScriptText(e.bodyPart,
                                        style: AppTypography.caption.copyWith(
                                            fontSize: 9.5,
                                            color: AppColors.red)),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: ScriptText(e.equipment,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.caption.copyWith(
                                            fontSize: 9.5,
                                            color: AppColors.textDim)),
                                  ),
                                ]),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

// ---------------------------------------------------------------- library B
// Rows: a thumbnail, the name, one quiet line of target and equipment, and the
// filter as a segmented row under the title.
Widget _libraryB() => Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _header('مكتبة التمارين'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(children: [
                  const Icon(Icons.search_rounded,
                      size: 18, color: AppColors.textDim),
                  const SizedBox(width: 8),
                  ScriptText('ابحث عن تمرين',
                      style: AppTypography.caption
                          .copyWith(fontSize: 12, color: AppColors.textDim)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              const SizedBox(width: 18),
              _chip('الكل', on: true),
              _chip('بار'),
              _chip('دمبل'),
              _chip('كابل'),
            ]),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                itemCount: _all.length,
                separatorBuilder: (_, __) => const Divider(
                    height: 1, color: AppColors.divider),
                itemBuilder: (_, i) {
                  final e = _all[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _still(e.id, size: 54),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ScriptText(e.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.label
                                      .copyWith(fontSize: 13.5)),
                              const SizedBox(height: 3),
                              ScriptText('${e.bodyPart} · ${e.equipment}',
                                  style: AppTypography.caption.copyWith(
                                      fontSize: 10.5,
                                      color: AppColors.textMuted)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_left_rounded,
                            size: 20, color: AppColors.textDim),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

// ---------------------------------------------------------------- library C
// Hero and shelves: one featured exercise full bleed, then a row per muscle
// group you can swipe.
Widget _libraryC() {
  Widget shelf(String title, List<Exercise> items) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: Row(
              children: [
                Container(
                    width: 3,
                    height: 14,
                    color: AppColors.red,
                    margin: const EdgeInsets.only(left: 8)),
                ScriptText(title,
                    style: AppTypography.sectionTitle.copyWith(fontSize: 14)),
                const Spacer(),
                ScriptText('الكل',
                    style: AppTypography.caption.copyWith(
                        fontSize: 10.5, color: AppColors.textMuted)),
              ],
            ),
          ),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _still(items[i].id, size: 78),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 78,
                    child: ScriptText(items[i].name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                            fontSize: 9.5, height: 1.25)),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  return Scaffold(
    body: SafeArea(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              SizedBox(height: 210, width: double.infinity, child: _still('0025')),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppColors.background.withValues(alpha: 0.92),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 18,
                left: 18,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(6)),
                      child: ScriptText('تمرين الأسبوع',
                          style: AppTypography.caption.copyWith(
                              fontSize: 9.5, color: Colors.white)),
                    ),
                    const SizedBox(height: 8),
                    ScriptText('barbell bench press',
                        style: AppTypography.screenTitle.copyWith(fontSize: 20)),
                    const SizedBox(height: 2),
                    ScriptText('الصدر · بار',
                        style: AppTypography.caption.copyWith(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          shelf('الصدر', _all.where((e) => e.bodyPart == 'chest').toList()),
          shelf('الظهر', _all.where((e) => e.bodyPart == 'back').toList()),
          shelf('الفخذ', _all.where((e) => e.bodyPart == 'upper legs').toList()),
        ],
      ),
    ),
  );
}

// -------------------------------------------------------------- schedule A
// A week strip over the day's sessions: the selected day is red, the list is
// the plan for that day.
Widget _scheduleA() {
  const days = ['السبت', 'الأحد', 'الاتنين', 'التلات', 'الأربع', 'الخميس', 'الجمعة'];
  return Scaffold(
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header('جدول الأسبوع', action: '15 ديسمبر'),
          SizedBox(
            height: 74,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
              children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Container(
                margin: const EdgeInsets.only(left: 6),
                decoration: BoxDecoration(
                  color: i == 1 ? AppColors.red : AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: i == 1 ? AppColors.red : AppColors.hairline),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ScriptText(days[i],
                        style: AppTypography.caption.copyWith(
                            fontSize: 9.5,
                            color: i == 1 ? Colors.white : AppColors.textMuted)),
                    const SizedBox(height: 4),
                    ScriptText('${14 + i}',
                        style: AppTypography.label.copyWith(
                            fontSize: 15,
                            color: i == 1 ? Colors.white : AppColors.textPrimary)),
                  ],
                ),
                  ),
                ),
              ],
            ),
            ),
          ),
          const SizedBox(height: 16),
          for (final s in const [
            ('7:00 ص', 'صدر وترايسبس', '6 تمارين · 45 دقيقة'),
            ('5:30 م', 'كارديو خفيف', '3 تمارين · 25 دقيقة'),
            ('8:15 م', 'تمدد وإطالة', '4 تمارين · 15 دقيقة'),
          ])
            Container(
              margin: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                        color: AppColors.redGlow,
                        borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.center,
                    child: ScriptText(s.$1,
                        style: AppTypography.label
                            .copyWith(fontSize: 11, color: AppColors.red)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(s.$2,
                            style: AppTypography.label.copyWith(fontSize: 14)),
                        const SizedBox(height: 3),
                        ScriptText(s.$3,
                            style: AppTypography.caption.copyWith(
                                fontSize: 10.5, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_left_rounded,
                      size: 20, color: AppColors.textDim),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

// -------------------------------------------------------------- schedule B
// The week as a table: seven columns, two bands a day, blocks coloured by kind.
Widget _scheduleB() {
  const days = ['سب', 'أح', 'نف', 'تل', 'أر', 'خم', 'جم'];
  const week = [
    ['', 'صدر\n7:00', '', 'ظهر\n6:30', '', 'كارديو\n7:00', ''],
    ['', '', 'رجل\n5:30', '', 'كتف\n6:00', '', ''],
  ];
  return Scaffold(
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header('جدول الأسبوع', action: '15 ديسمبر'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Center(
                      child: ScriptText(days[i],
                          style: AppTypography.caption.copyWith(
                              fontSize: 11,
                              color: i == 1
                                  ? AppColors.red
                                  : AppColors.textMuted)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final row in week)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Container(
                        height: 84,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: row[i].isEmpty
                              ? AppColors.surfaceAlt
                              : (i == 1 ? AppColors.red : AppColors.wine),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: row[i].isEmpty
                                  ? AppColors.hairline
                                  : (i == 1
                                      ? AppColors.red
                                      : AppColors.hairlineStrong)),
                        ),
                        padding: const EdgeInsets.all(7),
                        child: row[i].isEmpty
                            ? const SizedBox.shrink()
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  ScriptText(row[i].split('\n').first,
                                      maxLines: 1,
                                      style: AppTypography.label.copyWith(
                                          fontSize: 11,
                                          color: Colors.white)),
                                  const SizedBox(height: 3),
                                  ScriptText(row[i].split('\n').last,
                                      style: AppTypography.caption.copyWith(
                                          fontSize: 9,
                                          color: i == 1
                                              ? Colors.white
                                              : AppColors.textMuted)),
                                ],
                              ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(children: [
              Container(width: 10, height: 10, color: AppColors.red),
              const SizedBox(width: 6),
              ScriptText('اليوم',
                  style: AppTypography.caption
                      .copyWith(fontSize: 10, color: AppColors.textMuted)),
              const SizedBox(width: 14),
              Container(width: 10, height: 10, color: AppColors.wine),
              const SizedBox(width: 6),
              ScriptText('جلسة مخططة',
                  style: AppTypography.caption
                      .copyWith(fontSize: 10, color: AppColors.textMuted)),
            ]),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _still('0025', size: 54),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScriptText('جلسة اليوم',
                          style: AppTypography.caption.copyWith(
                              fontSize: 10, color: AppColors.red)),
                      const SizedBox(height: 3),
                      ScriptText('صدر وترايسبس · 6 تمارين',
                          style: AppTypography.label.copyWith(fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.play_arrow_rounded,
                    size: 22, color: AppColors.red),
              ]),
            ),
          ),
        ],
      ),
    ),
  );
}

// -------------------------------------------------------------- schedule C
// Agenda cards: a red rail per day, the day's sessions as rows with thumbnails.
Widget _scheduleC() {
  Widget day(String name, String date, List<Exercise> items) => Container(
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: AppColors.red),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      ScriptText(name,
                          style: AppTypography.label.copyWith(fontSize: 14)),
                      const SizedBox(width: 8),
                      ScriptText(date,
                          style: AppTypography.caption.copyWith(
                              fontSize: 10, color: AppColors.textDim)),
                      const Spacer(),
                      ScriptText('${items.length} تمارين',
                          style: AppTypography.caption.copyWith(
                              fontSize: 10, color: AppColors.red)),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      for (final e in items.take(4))
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: _still(e.id, size: 46),
                          ),
                        ),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      );

  return Scaffold(
    body: SafeArea(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _header('جدول الأسبوع', action: 'تعديل'),
          day('السبت', '20 ديسمبر', _all.sublist(0, 4)),
          day('الأحد', '21 ديسمبر', _all.sublist(2, 6)),
          day('الاتنين', '22 ديسمبر', _all.sublist(4, 8)),
        ],
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    for (final e in _all) {
      final f = File('tool/preview_stills/${e.id}.png');
      if (f.existsSync()) _stills[e.id] = await f.readAsBytes();
    }

  });

  testWidgets('library A', (t) => _shoot(t, 'design-library-a', _libraryA));
  testWidgets('library B', (t) => _shoot(t, 'design-library-b', _libraryB));
  testWidgets('library C', (t) => _shoot(t, 'design-library-c', _libraryC));
  testWidgets('schedule A', (t) => _shoot(t, 'design-schedule-a', _scheduleA));
  testWidgets('schedule B', (t) => _shoot(t, 'design-schedule-b', _scheduleB));
  testWidgets('schedule C', (t) => _shoot(t, 'design-schedule-c', _scheduleC));
}
