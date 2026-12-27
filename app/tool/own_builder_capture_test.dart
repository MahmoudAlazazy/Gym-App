// The client's own builder as it ships: the approved card shape with real
// catalogue rows.
//
//   cd backend && node dist/index.js &
//   flutter test --no-pub tool/own_builder_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/catalogue/data/datasources/api_catalogue_data_source.dart';
import 'package:gym_app/features/workouts/data/datasources/api_own_workout_source.dart';
import 'package:gym_app/features/workouts/presentation/screens/own_plan_builder_screen.dart';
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

  testWidgets('his own builder, Arabic and English', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    late List<OwnWorkoutItem> items;
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/demo_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      final catalogue = ApiCatalogueDataSource(CachedApiClient(api));
      items = [];
      final bench =
          await catalogue.byId('6b0700a2-0675-5a1e-b1f7-36a4935a5839');
      if (bench != null) {
        items.add(OwnWorkoutItem(
          name: bench.name,
          nameAr: bench.nameAr,
          catalogueId: bench.id,
          stillUrl: bench.mediaUrl,
          sets: 4,
          repLow: 6,
          repHigh: 8,
          restSeconds: 120,
          weightKg: 40,
        ));
      }
      final shoulder =
          await catalogue.byId('e0a81442-1d59-58b3-ae4f-b6e90676c487');
      if (shoulder != null) {
        items.add(OwnWorkoutItem(
          name: shoulder.name,
          nameAr: shoulder.nameAr,
          catalogueId: shoulder.id,
          stillUrl: shoulder.mediaUrl,
          sets: 3,
          repLow: 8,
          repHigh: 12,
          restSeconds: 90,
        ));
      }
    });
    expect(items.length, 2);

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const [Locale('ar'), Locale('en')]) {
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: OwnPlanBuilderScreen(
            initialTitle: 'MY PUSH DAY',
            initialItems: items,
          ),
        ));
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(MaterialApp));
        for (final item in items) {
          final url = item.stillUrl;
          if (url == null) continue;
          try {
            await precacheImage(NetworkImage(url), context);
          } catch (_) {}
        }
        await tester.pumpAndSettle();
      });
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
            'goldens/shipped-own-builder-${locale.languageCode}.png'),
      );
    }
  });
}
