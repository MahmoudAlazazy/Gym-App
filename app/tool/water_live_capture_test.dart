// The water card on the owner's own account, against the live data: the count
// the server holds, the card drawing it, and a tap written back and read again.
//
//   cd backend && PORT=8099 node dist/index.js &
//   flutter test --no-pub tool/water_live_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/constants/coach_defaults.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/home/data/api_water_repository.dart';
import 'package:gym_app/features/home/data/datasources/api_home_data_source.dart';
import 'package:gym_app/features/home/data/repositories/home_repository_impl.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_cubit.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/home/presentation/widgets/water_tracker.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:gym_app/features/home/domain/repositories/water_repository.dart';
import 'package:gym_app/features/home/domain/usecases/water_usecases.dart';
import 'package:gym_app/features/home/presentation/water_cubit.dart';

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

  testWidgets('the water card on his account, written and read back',
      (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    final water = ApiWaterRepository(api);
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/real_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });

    // Start from a known morning: nothing drunk yet.
    await tester.runAsync(() => water.setCups(0));
    final home = HomeCubit(LoadHomeOverview(
        HomeRepositoryImpl(ApiHomeDataSource(CachedApiClient(api)))));
    await tester.runAsync(home.load);

    tester.view.physicalSize = const Size(672, 1800);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: HomeScreen(
          controller: home, showTabBar: false, waterController: _cubit(water)),
    ));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final anchor = tester.element(find.byType(MaterialApp));
      await precacheImage(CoachDefaults.defaultPhoto, anchor);
    });
    await tester.pumpAndSettle();
    expect(find.text('0 / 8'), findsOneWidget);

    // Three cups, tapped on the card, each one a write to the live API.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(WaterCup).at(i));
      await tester.pump();
      // The write is a real round trip: give it the time a phone would take,
      // then take the frame the server's answer produced.
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('3 / 8'), findsOneWidget);

    // What the server holds now, read fresh rather than taken from the screen.
    late int saved;
    await tester.runAsync(() async {
      saved = (await water.read()).cups;
    });
    expect(saved, 3,
        reason: 'the taps have to be on the server, not only on the screen');

    // The coach's own avatar is a dead URL: the card falls back to the bundled
    // artwork, and that fallback needs the failed request plus a frame to
    // decode. Without these pumps the capture catches the empty instant.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pumpAndSettle();

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/pv-water-live-account.png'));

    // The coach photo on this screen is a remote picture: let its connection
    // and the API's pooled one close before the test ends.
    await tester.pump(const Duration(seconds: 16));
  });
}

/// The card's cubit over a fake, so a capture exercises the same path the app
/// has: use cases on top of the repository.
WaterCubit _cubit(WaterRepository repository) => WaterCubit(
      read: ReadWaterDay(repository),
      setCups: SetWaterCups(repository),
    );
