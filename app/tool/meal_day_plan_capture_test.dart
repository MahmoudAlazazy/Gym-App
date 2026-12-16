// The day screen with the coach's plan in it: what each meal is meant to hold,
// and the plan's own day totals as the target.
//
//   flutter test --no-pub tool/meal_day_plan_capture_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/meals/domain/entities/meal_entry.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_log_screen.dart';
import 'package:gym_app/features/nutrition/domain/nutrition_plan.dart';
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

// The API sends pg numeric as a string: parse it, the way the app's own
// repository does.
double _n(Object? v) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);

/// The plan the API answered with a minute ago, in the shape the app parses.
NutritionPlan _plan() {
  final raw = jsonDecode(File('/tmp/plan_live.json').readAsStringSync())['data'];
  final plan = raw['plan'] as Map<String, dynamic>;
  final meals = <PlanMeal>[];
  for (final m in (raw['meals'] as List).whereType<Map<String, dynamic>>()) {
    final totals = m['totals'] as Map<String, dynamic>? ?? const {};
    meals.add(PlanMeal(
      id: m['id'] as String,
      name: m['name'] as String? ?? '',
      note: m['note'] as String? ?? '',
      eatenToday: m['eaten_today'] as bool? ?? false,
      kcal: _n(totals['kcal']),
      protein: _n(totals['protein_g']),
      carbs: _n(totals['carbs_g']),
      fat: _n(totals['fat_g']),
      foods: [
        for (final i in (m['items'] as List).whereType<Map<String, dynamic>>())
          PlanFood(
            id: i['id'] as String?,
            foodId: i['food_id'] as String?,
            name: i['name'] as String? ?? '',
            nameAr: i['name_ar'] as String?,
            amountG: _n(i['amount_g']),
            kcal: i['kcal'] == null ? null : _n(i['kcal']),
          ),
      ],
    ));
  }
  final totals = raw['totals'] as Map<String, dynamic>? ?? const {};
  return NutritionPlan(
    id: plan['id'] as String,
    title: plan['title'] as String? ?? '',
    note: plan['note'] as String? ?? '',
    coachName: plan['coach_name'] as String?,
    meals: meals,
    kcal: _n(totals['kcal']),
    protein: _n(totals['protein_g']),
    carbs: _n(totals['carbs_g']),
    fat: _n(totals['fat_g']),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('the day screen carries the plan and its targets', (tester) async {
    tester.view.physicalSize = const Size(672, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: MealLogScreen(
        day: DateTime(2026, 12, 16),
        plan: _plan(),
        entries: const <MealEntry>[],
        onAddEntry: (_) {},
        onAddPhoto: (_) {},
        onSwapFood: (_) {},
      ),
    ));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/meal-day-plan-ar.png'));
  });
}
