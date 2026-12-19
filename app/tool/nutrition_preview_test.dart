// Real captures of the nutrition screens, against the live API.
//
// The plan is read from the API inside runAsync (real network), then handed to
// the shipped screen through its own repository seam: the screen draws the rows
// the server returned, and nothing is invented for the frame.
//
//   flutter test tool/nutrition_preview_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/home/data/datasources/api_home_data_source.dart';
import 'package:gym_app/features/home/data/repositories/home_repository_impl.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_cubit.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/nutrition/data/api_nutrition_repository.dart';
import 'package:gym_app/features/nutrition/domain/nutrition_plan.dart';
import 'package:gym_app/features/nutrition/presentation/nutrition_plan_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'nutrition_harness.dart';
import 'package:gym_app/features/nutrition/domain/usecases/nutrition_usecases.dart';

const _base = 'https://fitclub-api-9nnt.onrender.com';
const _email = 'demo.client1@fitclub-demo.test';
const _password = 'Demo!2026';

/// The shipped repository with the live plan already in hand: the screen draws
/// exactly the rows the server returned.
class _Preloaded extends ApiNutritionRepository {
  _Preloaded(this.plan_, this.client) : super(client);

  final NutritionPlan? plan_;
  final ApiClient client;

  @override
  Future<NutritionPlan?> plan() async => plan_;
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

Future<void> _shoot(WidgetTester tester, String name, Widget screen,
    {String locale = 'en'}) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: Locale(locale),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: KeyedSubtree(key: ValueKey('$name-$locale'), child: screen),
  ));
  await tester.pumpAndSettle();
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the nutrition plan as the demo client sees it', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: _base);
    late NutritionPlan? plan;
    late HomeCubit home;
    await tester.runAsync(() async {
      await AuthApiDataSource(api, tokens)
          .signIn(email: _email, password: _password);
      plan = await ApiNutritionRepository(api).plan();
      home = HomeCubit(LoadHomeOverview(
          HomeRepositoryImpl(ApiHomeDataSource(CachedApiClient(api)))));
      await home.load();
    });
    expect(plan, isNotNull,
        reason: 'the live plan must exist for a real capture');
    final repository = _Preloaded(plan, api);

    // 1. The dashboard, with the nutrition card in place.
    await _shoot(
        tester,
        'pv-client-dashboard-nutrition',
        HomeScreen(
            controller: home,
            showTabBar: true,
            nutritionPlanLoader: LoadNutritionPlan(repository)));

    // 2. The plan itself, meal by meal.
    await _shoot(tester, 'pv-client-nutrition-plan',
        NutritionPlanScreen(controller: nutritionPlanCubitFor(repository)));

    // 3. The same plan in Arabic, where the card and the rows mirror.
    await _shoot(tester, 'pv-client-nutrition-plan-ar',
        NutritionPlanScreen(controller: nutritionPlanCubitFor(repository)),
        locale: 'ar');
  });
}
