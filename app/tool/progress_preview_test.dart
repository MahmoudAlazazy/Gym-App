// Real capture of the client Progress screen for Mahmoud's own account.
//
// The app talks to the API the way it ships: ApiProgressDataSource over
// ApiClient, one GET /api/v1/client/progress with his access token. The only
// thing that differs from production is the host: the local build of the same
// server, on the same database, because the deployed instance signs tokens with
// its own secret and I do not have his password.
//
//   flutter test tool/progress_preview_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/progress/data/datasources/api_progress_data_source.dart';
import 'package:gym_app/features/progress/data/repositories/progress_repository_impl.dart';
import 'package:gym_app/features/progress/domain/usecases/load_progress.dart';
import 'package:gym_app/features/progress/presentation/progress_cubit.dart';
import 'package:gym_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

const _base = 'http://localhost:8099';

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

  testWidgets('the progress screen as his account sees it', (tester) async {
    final token = File('/tmp/progress_token.txt').readAsStringSync().trim();
    final tokens = InMemoryTokenStore();
    await tokens.save(accessToken: token, refreshToken: 'unused');
    final api = ApiClient(tokenStore: tokens, baseUrl: _base);

    final controller = ProgressCubit(
      LoadProgress(ProgressRepositoryImpl(ApiProgressDataSource(api))),
    );
    await tester.runAsync(() async {
      await controller.load();
    });
    expect(controller.state.failure, isNull,
        reason:
            'the live read must succeed for a real capture: ${controller.state.failure}');
    final summary = controller.state.summary;
    expect(summary, isNotNull, reason: 'the live summary must come back');
    expect(summary!.sessions, isNotEmpty,
        reason: 'the capture must show real sessions, not the empty state');
    debugPrint('sessions=${summary.sessions.length} sets=${summary.totalSets} '
        'volume=${summary.totalVolumeKg} week=${summary.weekSets}');

    await _shoot(
        tester, 'pv-client-progress', ProgressScreen(controller: controller));
    await _shoot(
        tester, 'pv-client-progress-ar', ProgressScreen(controller: controller),
        locale: 'ar');

    // ApiClient arms a request timeout that outlives the response; let it fire
    // so the test ends with no pending timers.
    await tester.pump(const Duration(seconds: 25));
  });
}
