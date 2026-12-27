// The client's food picker with its shelves: everything on opening, then the
// same list narrowed to chicken. Offline and fixed, so the pictures show the
// screen's own layout and nothing else.
//
//   flutter test --no-pub tool/food_filters_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/meals/domain/entities/food_hit.dart';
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
  for (final path in [
    '/workspace/flutter-sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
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

/// One row of the catalogue, as the API hands it over.
FoodHit _row(String id, String name, String ar, double kcal, double p,
        double c, double f) =>
    FoodHit(
      id: id,
      name: name,
      nameAr: ar,
      kcalPer100: kcal,
      proteinPer100: p,
      carbsPer100: c,
      fatPer100: f,
    );

/// A page from every shelf, so each chip has food under it.
final List<FoodHit> _pool = [
  _row('1', 'Chicken breast, grilled', 'صدور دجاج مشوية', 165, 31, 0, 3.6),
  _row('2', 'Chicken thigh, roasted', 'أوراك دجاج مشوية', 209, 26, 0, 11),
  _row('3', 'Turkey breast', 'صدور ديك رومي', 135, 30, 0, 1),
  _row('4', 'Beef steak, lean', 'ستيك بقري', 217, 26, 0, 12),
  _row('5', 'Lamb chops', 'ريش ضاني', 294, 25, 0, 21),
  _row('6', 'Salmon fillet', 'فيليه سلمون', 208, 20, 0, 13),
  _row('7', 'Tuna, canned in water', 'تونة معلبة', 116, 26, 0, 1),
  _row('8', 'Shrimp, boiled', 'جمبري مسلوق', 99, 24, 0.2, 0.3),
  _row('9', 'Egg, whole, boiled', 'بيضة مسلوقة', 155, 13, 1.1, 11),
  _row('10', 'Milk, full fat', 'لبن كامل الدسم', 61, 3.2, 4.8, 3.3),
  _row('11', 'Greek yogurt', 'زبادي يوناني', 97, 9, 3.9, 5),
  _row('12', 'White cheese', 'جبنة بيضاء', 264, 14, 4, 21),
  _row('13', 'White rice, cooked', 'أرز أبيض مسلوق', 130, 2.7, 28, 0.3),
  _row('14', 'Whole wheat bread', 'عيش بلدي', 247, 13, 41, 3.4),
  _row('15', 'Oats', 'شوفان', 389, 17, 66, 6.9),
  _row('16', 'Tomato', 'طماطم', 18, 0.9, 3.9, 0.2),
  _row('17', 'Cucumber', 'خيار', 15, 0.7, 3.6, 0.1),
  _row('18', 'Broccoli', 'بروكلي', 34, 2.8, 6.6, 0.4),
  _row('19', 'Apple', 'تفاح', 52, 0.3, 14, 0.2),
  _row('20', 'Banana', 'موز', 89, 1.1, 23, 0.3),
  _row('21', 'Almonds', 'لوز', 579, 21, 22, 50),
  _row('22', 'Walnuts', 'جوز', 654, 15, 14, 65),
  _row('23', 'Lentils, cooked', 'عدس مسلوق', 116, 9, 20, 0.4),
  _row('24', 'Chickpeas, boiled', 'حمص مسلوق', 164, 8.9, 27, 2.6),
];

Future<void> _shoot(WidgetTester tester, String name, String locale) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: Locale(locale),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: KeyedSubtree(
      key: ValueKey('$name-$locale'),
      child: FoodSearchScreen(
        search: (_) async => _pool,
        onLog: (_, __, ___) async {},
      ),
    ),
  ));
  await tester.pumpAndSettle();
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('the picker opens on the catalogue', (tester) async {
    await _shoot(tester, 'food-filters-all-ar', 'ar');
  });

  testWidgets('the picker narrowed to chicken', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: FoodSearchScreen(
        search: (_) async => _pool,
        onLog: (_, __, ___) async {},
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('دواجن'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/food-filters-chicken-ar.png'));
  });
}
