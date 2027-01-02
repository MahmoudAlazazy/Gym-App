// The picker against the live catalogue: a full list in Arabic, and the search
// narrowing it. The screen that was empty.
//
//   flutter test --no-pub tool/picker_live_capture_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/hosts/catalogue_picker_host.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_filters.dart';
import 'package:gym_app/features/catalogue/domain/repositories/catalogue_repository.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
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
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

class _Replay implements CatalogueRepository {
  _Replay(this.rows);
  final List<CatalogueExercise> rows;

  @override
  Future<List<CatalogueExercise>> browse({
    String query = '',
    String? bodyPart,
    String? equipment,
    String? target,
    int limit = 50,
    int page = 1,
  }) async =>
      rows;

  @override
  Future<CatalogueExercise?> byId(String id) async =>
      rows.where((r) => r.id == id).firstOrNull;
  @override
  Future<int> count(
      {String query = '',
      String? bodyPart,
      String? equipment,
      String? target}) async =>
      (await browse(query: query, bodyPart: bodyPart, equipment: equipment))
          .length;


  /// The values the picker's sheets offer, off the rows this harness replays.
  @override
  Future<CatalogueFilters> filters() async => CatalogueFilters(
        bodyParts: {for (final r in rows) r.bodyPart}.toList()..sort(),
        equipment: {for (final r in rows) r.equipment}.toList()..sort(),
        targetMuscles: {
          for (final r in rows)
            if ((r.targetMuscle ?? '').isNotEmpty) r.targetMuscle!,
        }.toList()
          ..sort(),
      );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the picker holds the catalogue', (tester) async {
    // The renderer cannot reach the network, so the rows it draws are the live
    // API's own answer, captured a minute earlier into this file: same fields,
    // same Arabic, same order.
    final rows = <CatalogueExercise>[];
    final raw = jsonDecode(File('/tmp/catalogue_live.json').readAsStringSync());
    for (final item in (raw['data']['items'] as List)) {
      final m = item as Map<String, dynamic>;
      rows.add(CatalogueExercise(
        id: m['id'] as String,
        name: m['name'] as String,
        nameAr: m['name_ar'] as String?,
        bodyPart: m['body_part'] as String,
        bodyPartAr: m['body_part_ar'] as String?,
        equipment: m['equipment'] as String,
        equipmentAr: m['equipment_ar'] as String?,
        targetMuscle: m['target_muscle'] as String?,
        targetMuscleAr: m['target_muscle_ar'] as String?,
      ));
    }
    final replayed = BrowseCatalogue(_Replay(rows));

    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: CataloguePickerHost(browse: replayed, onDone: (_) {}),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/picker-full-ar.png'));

    // The search field, on the same list.
    await tester.enterText(find.byType(TextField).first, 'بنش');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/picker-search-ar.png'));
  });
}
