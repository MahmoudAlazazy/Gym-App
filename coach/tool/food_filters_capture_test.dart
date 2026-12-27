// The coach's two food pickers with their shelves: everything on opening, then
// the same list narrowed to chicken. Offline and fixed, so the pictures show the
// shipped widgets and nothing else.
//
//   flutter test tool/food_filters_capture_test.dart --update-goldens
import 'dart:io';
import 'dart:typed_data';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/core/ui/theme/app_colors.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/meals/data/barcode_lookup.dart';
import 'package:fit_club_coach/features/meals/data/meals_repository.dart';
import 'package:fit_club_coach/features/meals/di/meals_module.dart';
import 'package:fit_club_coach/features/meals/domain/coach_meal.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_editor_screen.dart';
import 'package:fit_club_coach/features/nutrition/api_nutrition_repository.dart';
import 'package:fit_club_coach/features/nutrition/nutrition_plan.dart';
import 'package:fit_club_coach/features/nutrition/widgets/food_search_sheet.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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

FoodRow _planRow(String id, String name, String ar, double kcal, double p,
        double c, double f) =>
    FoodRow(id: id, name: name, nameAr: ar, kcal: kcal, protein: p, carbs: c, fat: f);

CatalogueFood _food(int id, String name, String ar, double kcal) =>
    CatalogueFood(fdcId: id, nameEn: name, nameAr: ar, kcal: kcal);

/// One page from every shelf, so each chip has food under it.
final List<FoodRow> _planPool = [
  _planRow('1', 'Chicken breast, grilled', 'صدور دجاج مشوية', 165, 31, 0, 3.6),
  _planRow('2', 'Chicken thigh, roasted', 'أوراك دجاج مشوية', 209, 26, 0, 11),
  _planRow('3', 'Turkey breast', 'صدور ديك رومي', 135, 30, 0, 1),
  _planRow('4', 'Beef steak, lean', 'ستيك بقري', 217, 26, 0, 12),
  _planRow('5', 'Lamb chops', 'ريش ضاني', 294, 25, 0, 21),
  _planRow('6', 'Salmon fillet', 'فيليه سلمون', 208, 20, 0, 13),
  _planRow('7', 'Tuna, canned in water', 'تونة معلبة', 116, 26, 0, 1),
  _planRow('8', 'Egg, whole, boiled', 'بيضة مسلوقة', 155, 13, 1.1, 11),
  _planRow('9', 'Milk, full fat', 'لبن كامل الدسم', 61, 3.2, 4.8, 3.3),
  _planRow('10', 'Greek yogurt', 'زبادي يوناني', 97, 9, 3.9, 5),
  _planRow('11', 'White rice, cooked', 'أرز أبيض مسلوق', 130, 2.7, 28, 0.3),
  _planRow('12', 'Whole wheat bread', 'عيش بلدي', 247, 13, 41, 3.4),
  _planRow('13', 'Tomato', 'طماطم', 18, 0.9, 3.9, 0.2),
  _planRow('14', 'Broccoli', 'بروكلي', 34, 2.8, 6.6, 0.4),
  _planRow('15', 'Apple', 'تفاح', 52, 0.3, 14, 0.2),
  _planRow('16', 'Almonds', 'لوز', 579, 21, 22, 50),
  _planRow('17', 'Lentils, cooked', 'عدس مسلوق', 116, 9, 20, 0.4),
  _planRow('18', 'Chickpeas, boiled', 'حمص مسلوق', 164, 8.9, 27, 2.6),
];

final List<CatalogueFood> _catalogue = [
  _food(1, 'Chicken breast, grilled', 'صدور دجاج مشوية', 165),
  _food(2, 'Chicken thigh, roasted', 'أوراك دجاج مشوية', 209),
  _food(3, 'Beef steak, lean', 'ستيك بقري', 217),
  _food(4, 'Salmon fillet', 'فيليه سلمون', 208),
  _food(5, 'Egg, whole, boiled', 'بيضة مسلوقة', 155),
  _food(6, 'Milk, full fat', 'لبن كامل الدسم', 61),
  _food(7, 'White rice, cooked', 'أرز أبيض مسلوق', 130),
  _food(8, 'Tomato', 'طماطم', 18),
  _food(9, 'Apple', 'تفاح', 52),
  _food(10, 'Almonds', 'لوز', 579),
  _food(11, 'Lentils, cooked', 'عدس مسلوق', 116),
];

class _PlanSource extends ApiNutritionRepository {
  _PlanSource(ApiClient client) : super(client);

  @override
  Future<List<FoodRow>> searchFoods(String query, {int limit = 30}) async =>
      _planPool;
}

class _Meals implements MealsRepository {
  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async => const [];

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async => _catalogue;

  @override
  Future<String> saveMeal(CoachMealDraft draft) async => 'm-1';

  @override
  Future<void> deleteMeal(String id) async {}

  @override
  Future<String> uploadPhoto(
          {required Uint8List bytes, required String extension}) async =>
      'p';

  @override
  Future<String?> photoUrl(String path) async => null;
}

class _Barcode implements BarcodeLookup {
  @override
  Future<BarcodeProduct?> byBarcode(String code) async => null;
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: child,
  ));
  await tester.pumpAndSettle();
}

Future<void> _shoot(WidgetTester tester, String name) async {
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    registerMealsModule(mealsContainer,
        repository: _Meals(), barcode: _Barcode());
  });

  testWidgets('the plan food sheet opens on the catalogue', (tester) async {
    final repo = _PlanSource(ApiClient(tokenStore: InMemoryTokenStore()));
    await _pump(
      tester,
      Scaffold(
        backgroundColor: AppColors.background,
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppColors.sheet,
                builder: (_) => FoodSearchSheet(
                    repository: repo, l: AppLocalizations.of(context)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await _shoot(tester, 'coach-plan-food-sheet-all-ar');
  });

  testWidgets('the plan food sheet narrowed to chicken', (tester) async {
    final repo = _PlanSource(ApiClient(tokenStore: InMemoryTokenStore()));
    await _pump(
      tester,
      Scaffold(
        backgroundColor: AppColors.background,
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: AppColors.sheet,
                builder: (_) => FoodSearchSheet(
                    repository: repo, l: AppLocalizations.of(context)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('دواجن'));
    await tester.pumpAndSettle();
    await _shoot(tester, 'coach-plan-food-sheet-chicken-ar');
  });

  testWidgets('the meal editor catalogue opens on the catalogue', (tester) async {
    await _pump(tester, MealEditorScreen(repository: _Meals()));
    final openCatalogue = find.text('من كتالوج الأكل');
    await tester.ensureVisible(openCatalogue);
    await tester.pumpAndSettle();
    await tester.tap(openCatalogue);
    await tester.pumpAndSettle();
    await _shoot(tester, 'coach-meal-catalogue-all-ar');
  });

  testWidgets('the meal editor catalogue narrowed to chicken', (tester) async {
    await _pump(tester, MealEditorScreen(repository: _Meals()));
    final openCatalogue = find.text('من كتالوج الأكل');
    await tester.ensureVisible(openCatalogue);
    await tester.pumpAndSettle();
    await tester.tap(openCatalogue);
    await tester.pumpAndSettle();
    final chip = find.text('دواجن');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip, warnIfMissed: false);
    await tester.pumpAndSettle();
    await _shoot(tester, 'coach-meal-catalogue-chicken-ar');
  });
}
