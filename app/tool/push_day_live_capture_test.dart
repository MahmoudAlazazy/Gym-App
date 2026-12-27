// Push day on his own account, against the live API: the session the server
// holds for today, its coach, its exercises and their sets.
//
//   flutter test --no-pub tool/push_day_live_capture_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/home/data/datasources/api_home_data_source.dart';
import 'package:gym_app/features/home/data/repositories/home_repository_impl.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/presentation/home_cubit.dart';
import 'package:gym_app/features/workouts/presentation/screens/push_day_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'stills_overrides.dart';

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

  testWidgets('push day on his account, from the live API', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    final controller = HomeCubit(LoadHomeOverview(
        HomeRepositoryImpl(ApiHomeDataSource(CachedApiClient(api)))));
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/prod_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
      await controller.load();
    });
    expect(controller.state.overview?.today, isNotNull,
        reason: 'the capture is of a day that has a session');

    // The catalogue's pictures are webp: serve the png copies so the capture
    // shows the picture the phone draws.
    final stills = jsonDecode(File('/tmp/stills/index.json').readAsStringSync())
        as Map<String, dynamic>;
    HttpOverrides.global = StillsOverrides(StillsClient(
        {for (final e in stills.entries) e.key: e.value as String}));
    addTearDown(() => HttpOverrides.global = null);

    tester.view.physicalSize = const Size(672, 1500);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const ['ar', 'en']) {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: PushDayScreen(controller: controller, onOpenExercise: (_) {}),
      ));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final anchor = tester.element(find.byType(PushDayScreen));
        for (final e in controller.state.overview?.today?.exercises ??
            const <WorkoutExercise>[]) {
          final url = e.mediaUrl;
          if (url == null || url.isEmpty) continue;
          try {
            await precacheImage(NetworkImage(url), anchor)
                .timeout(const Duration(seconds: 3));
          } catch (_) {
            // A picture that does not load is the row's own fallback's problem.
          }
        }
      });
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-pushday-live-$locale.png'));
      // The end of the list, so every row can be checked for clipping rather
      // than only the ones above the fold.
      await tester.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -420));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-pushday-end-$locale.png'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
    await controller.close();
    await tester.pump(const Duration(seconds: 21));
  });
}
