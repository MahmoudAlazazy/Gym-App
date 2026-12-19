// Two captures from the running app against the live API: the exercise
// library as a grid of cards, and the week as a strip of days over the day's
// sessions. The account is the demo client, so the data is the real one.
//
//   flutter test tool/library_schedule_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/catalogue/data/datasources/api_catalogue_data_source.dart';
import 'package:gym_app/features/catalogue/data/repositories/catalogue_repository_impl.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/features/plan/data/datasources/api_week_plan_data_source.dart';
import 'package:gym_app/features/plan/data/repositories/week_plan_repository_impl.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/weekly_schedule_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_controller.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

const _base = 'https://fitclub-api-9nnt.onrender.com';
const _email = 'demo.client1@fitclub-demo.test';
const _password = 'Demo!2026';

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

Future<void> _shoot(WidgetTester tester, String name, Widget child) async {
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  final app = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: child,
  );
  // The screen's own read runs in initState, and a real request cannot finish
  // under the fake clock: pump it inside runAsync so the live data lands.
  await tester.runAsync(() async {
    HttpOverrides.global = null;
    await tester.pumpWidget(app);
    await Future<void>.delayed(const Duration(seconds: 5));
  });
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(seconds: 2));
  });
  await tester.pumpAndSettle();
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    // The test binding answers every image request with a 400 so a suite never
    // touches the network. These captures are of the live app, so the stills
    // are fetched for real.
    debugNetworkImageHttpClientProvider = () => HttpClient();
    await _loadFonts();
  });

  testWidgets('live: the library grid', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: _base);
    await tester.runAsync(() async {
      await AuthApiDataSource(api, tokens).signIn(email: _email, password: _password);
    });
    final browse = BrowseCatalogue(CatalogueRepositoryImpl(
        ApiCatalogueDataSource(CachedApiClient(api))));
    await _shoot(
        tester,
        'live-library-grid',
        AllExercisesScreen(browse: browse, onOpen: (_) {}));
  });

  testWidgets('live: the week schedule', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: _base);
    await tester.runAsync(() async {
      await AuthApiDataSource(api, tokens).signIn(email: _email, password: _password);
    });
    final load = LoadWeekPlan(WeekPlanRepositoryImpl(ApiWeekPlanDataSource(CachedApiClient(api))));
    await _shoot(
        tester,
        'live-week-schedule',
        WeeklyScheduleScreen(controller: WeekPlanController(load)));
  });
}
