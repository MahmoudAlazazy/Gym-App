// The client's targets screen, from his own account: what he is on, what the app
// suggests from his answers, and the one action he has.
//
//   flutter test --no-pub tool/targets_live_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/onboarding/data/datasources/api_goal_profile_data_source.dart';
import 'package:gym_app/features/onboarding/domain/usecases/goal_usecases.dart';
import 'package:gym_app/features/targets/data/datasources/api_targets_data_source.dart';
import 'package:gym_app/features/targets/data/repositories/targets_repository_impl.dart';
import 'package:gym_app/features/targets/domain/usecases/target_usecases.dart';
import 'package:gym_app/features/targets/presentation/targets_host.dart';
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

  // Two states, two accounts: his, which has a coach, and the trial client,
  // which has none.
  for (final state in const [
    (token: '/tmp/prod_tok.txt', prefix: 'pv-targets-live'),
    (token: '/tmp/trial_tok.txt', prefix: 'pv-targets-nocoach'),
  ]) {
    testWidgets('targets on ${state.prefix}, from the live API',
        (tester) async {
      final tokens = InMemoryTokenStore();
      final api = ApiClient(
          tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
      await tester.runAsync(() async {
        await tokens.save(
            accessToken: File(state.token).readAsStringSync().trim(),
            refreshToken: 'unused');
      });
      final auth = AuthRepositoryImpl(AuthApiDataSource(api, tokens));
      final goals = ApiGoalProfileDataSource(api);
      final targets = TargetsRepositoryImpl(ApiTargetsDataSource(api));

      tester.view.physicalSize = const Size(672, 1500);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      for (final locale in const ['ar', 'en']) {
        // The reads are real HTTP, so the frame that starts them has to run in
        // real time: in the test's own clock the client's timeout would fire
        // before the socket could answer.
        await tester.runAsync(() async {
          await tester.pumpWidget(MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            locale: Locale(locale),
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: TargetsHost(
              loadUser: LoadCurrentUser(auth),
              loadGoal: LoadGoalProfile(goals),
              loadCurrent: LoadCurrentTarget(targets),
              // The action is not tapped in a capture: it would put a request in
              // the coach's queue.
              suggest: null,
            ),
          ));
          await Future<void>.delayed(const Duration(seconds: 3));
        });
        await tester.pumpAndSettle();
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/${state.prefix}-$locale.png'));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
      await tester.pump(const Duration(seconds: 21));
    });
  }
}
