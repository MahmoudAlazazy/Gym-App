// The add-exercise picker as a list: the search, the two sheet buttons, the
// heading, one row per exercise, and the red bar that carries the picks back.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_filters.dart';
import 'package:gym_app/features/catalogue/domain/repositories/catalogue_repository.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/domain/usecases/load_catalogue_filters.dart';
import 'package:gym_app/features/catalogue/presentation/screens/exercise_picker_screen.dart';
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
    '/opt/hostedtoolcache/flutter/stable-3.50.4-x64/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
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

const List<(String, String, String)> _rows = [
  ('ex-1', 'barbell bench press', 'الصدر'),
  ('ex-2', 'dumbbell curl', 'العضلة ذات الرأسين'),
  ('ex-3', 'barbell row', 'الظهر'),
  ('ex-4', 'squat', 'الفخذ'),
  ('ex-5', 'lateral raise', 'الأكتاف'),
  ('ex-6', 'cable pushdown', 'ترايبسيبس'),
];

class _Catalogue implements CatalogueRepository {
  @override
  Future<List<CatalogueExercise>> browse({
    String query = '',
    String? bodyPart,
    String? equipment,
    String? target,
    int limit = 50,
    int page = 1,
  }) async =>
      [
        for (final (id, name, part) in _rows)
          CatalogueExercise(
              id: id,
              name: name,
              nameAr: name,
              bodyPart: part,
              equipment: 'barbell',
              targetMuscle: part),
      ];

  @override
  Future<CatalogueExercise?> byId(String id) async => null;

  @override
  Future<int> count(
          {String query = '',
          String? bodyPart,
          String? equipment,
          String? target}) async =>
      _rows.length;

  @override
  Future<CatalogueFilters> filters() async => const CatalogueFilters(
        bodyParts: ['chest', 'back', 'upper legs'],
        equipment: ['barbell', 'dumbbell'],
        targetMuscles: ['pectorals', 'lats'],
      );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('the picker as a list', (tester) async {
    tester.view.physicalSize = const Size(1080, 2100);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final repo = _Catalogue();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        backgroundColor: const Color(0xFF0B0B0B),
        body: SafeArea(
          child: ExercisePickerScreen(
            browse: BrowseCatalogue(repo),
            filterValues: LoadCatalogueFilters(repo),
            onDone: (_) {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    // Two rows ticked, so the bar shows what it carries.
    await tester.tap(find.byKey(const ValueKey('picker-row-ex-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('picker-row-ex-3')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/picker-list-ar.png'));
  });
}
