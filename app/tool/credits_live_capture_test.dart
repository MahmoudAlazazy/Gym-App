// The credits screen with the licences read from the live API.
//
//   flutter test --no-pub tool/credits_live_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/credits/data/datasources/api_attribution_data_source.dart';
import 'package:gym_app/features/credits/domain/entities/exercise_attribution.dart';
import 'package:gym_app/features/credits/presentation/screens/credits_screen.dart';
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
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('credits, read from the live catalogue terms', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    late List<ExerciseAttribution> rows;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/prod_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      rows = await ApiAttributionDataSource(api).attributions();
    });
    expect(rows, isNotEmpty,
        reason: 'the API has to answer before the screen can show it');

    tester.view.physicalSize = const Size(672, 1400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const ['ar', 'en']) {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: CreditsScreen(attributions: rows),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-credits-live-$locale.png'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(seconds: 21));
  });
}
