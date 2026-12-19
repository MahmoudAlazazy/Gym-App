// The Plans screen as it now ships: his own workout among the coach's, and the
// offer when the week holds nothing.
//
//   cd backend && node dist/index.js &
//   flutter test --no-pub tool/plans_live_capture_test.dart --update-goldens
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

  testWidgets('the plans screen with his own workout and with nothing',
      (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: 'http://localhost:8099');
    final source = ApiWeekPlanDataSource(CachedApiClient(api));
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/demo_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });

    tester.view.physicalSize = const Size(672, 1900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Future<void> shoot(String name, WeekPlan? plan) async {
      final controller = WeekPlanController(
        LoadWeekPlan(_Fixed(source, plan)),
      );
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: YourPlanScreen(
              controller: controller, onBuildOwn: () {}, onOpenSession: (_) {}),
        ));
        await controller.load();
        await tester.pumpAndSettle();
      });
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    }

    // The real week from the API, with his own workout in it.
    WeekPlan? real;
    await tester.runAsync(() async {
      real = await source.current(today: DateTime.now());
    });
    expect(real, isNotNull);
    expect(real!.sessions.any((s) => s.mine), isTrue,
        reason: 'his own workout has to come back with the week');
    await shoot('pv-plans-own-live', real);

    // Nothing at all: no programme, nothing of his own.
    await shoot(
      'pv-plans-empty-live',
      const WeekPlan(weekIndex: 1, weeks: 1, sessions: []),
    );
  });
}

/// Hands the screen a plan it already has, so the capture is of the screen and
/// not of a network read.
class _Fixed implements WeekPlanRepository {
  _Fixed(this._source, this._plan);
  final ApiWeekPlanDataSource _source;
  final WeekPlan? _plan;

  @override
  Future<WeekPlan?> current({required DateTime today}) async => _plan;
}
