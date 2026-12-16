// The food search in Arabic, with the catalogue's own answer.
//
//   flutter test --no-pub tool/food_search_ar_capture_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/meals/data/datasources/api_food_search.dart';
import 'package:gym_app/features/meals/presentation/screens/food_search_screen.dart';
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

double _n(Object? v) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);

List<FoodHit> _hits() {
  final raw = jsonDecode(File('/tmp/foods_ar.json').readAsStringSync());
  final items = (raw['data'] as Map<String, dynamic>)['items'] as List;
  return [
    for (final i in items.whereType<Map<String, dynamic>>())
      FoodHit(
        id: i['id'] as String,
        name: i['name'] as String,
        nameAr: i['name_ar'] as String?,
        kcalPer100: _n(i['kcal']),
        proteinPer100: _n(i['protein_g']),
        carbsPer100: _n(i['carbs_g']),
        fatPer100: _n(i['fat_g']),
      ),
  ];
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('the food search answers in Arabic', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final rows = _hits();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: FoodSearchScreen(search: (_) async => rows, onLog: (_, __, ___) async {}),
    ));
    await tester.pumpAndSettle();
    // The query and the answer come from the caller: one capture per search.
    final query = Platform.environment['FOOD_QUERY'] ?? 'دجاج';
    await tester.enterText(find.byType(TextField).first, query);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/food-search-ar-${Platform.environment['FOOD_OUT'] ?? 'x'}.png'));
  });
}
