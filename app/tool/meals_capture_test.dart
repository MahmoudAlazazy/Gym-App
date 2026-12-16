// The two meal states: the food catalogue for a client with no plan to follow,
// and the coach's plan for one who has.
//
//   flutter test --no-pub tool/meals_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/plan/data/datasources/api_week_plan_data_source.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_controller.dart';
import 'package:gym_app/features/meals/data/datasources/api_food_search.dart';
import 'package:gym_app/features/meals/presentation/screens/food_search_screen.dart';
import 'package:gym_app/features/nutrition/data/api_nutrition_repository.dart';
import 'package:gym_app/features/nutrition/presentation/nutrition_plan_screen.dart';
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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the catalogue search and the coach plan', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    final search = ApiFoodSearch(api);
    final plan = ApiNutritionRepository(api);
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/prod_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });

    tester.view.physicalSize = const Size(672, 2000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    // The catalogue really answers: the search is the server's.
    var hits = <FoodHit>[];
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 4 && hits.isEmpty; attempt++) {
        if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 3));
        hits = await search('chicken');
      }
    });
    expect(hits, isNotEmpty,
        reason: 'the food catalogue returned nothing for chicken');

    for (final locale in const [Locale('ar'), Locale('en')]) {
      final code = locale.languageCode;
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: FoodSearchScreen(
          // The hits were read from the server above; handing them back here keeps
          // the capture about the screen, not about the fake clock.
          search: (query) async => hits,
          onLog: (food, grams, slot) async {},
        ),
      ));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'chicken');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(
          find.textContaining('kcal').evaluate().isNotEmpty ||
              find.textContaining('سعرة').evaluate().isNotEmpty,
          isTrue,
          reason: 'the rows carry their per-100 g numbers');
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-food-search-$code.png'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }

    // The other state: the plan his coach sent, with today's ticks. It reads a
    // test client who was actually sent one, because the live account has a coach
    // but no plan yet.
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/plan_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });
    final loaded = <String, dynamic>{};
    await tester.runAsync(() async {
      loaded['plan'] = await plan.plan();
    });
    expect(loaded['plan'], isNotNull,
        reason: 'the client has a plan from his coach');
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: NutritionPlanScreen(repository: plan),
      ));
      await Future<void>.delayed(const Duration(seconds: 4));
    });
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/pv-meal-plan-ar.png'));
  });
}
