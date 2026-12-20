// The page the red "next up" card opens, read live: the client's own assignment
// from the API, its exercises and the coach's numbers. Arabic.
//
//   flutter test --no-pub tool/session_page_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/workout_detail_cubit.dart';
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

  testWidgets('the session the next-up card opens', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/user_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });

    tester.view.physicalSize = const Size(672, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final controller = WorkoutDetailCubit(
        ApiWorkoutDetailSource(api), 'd0b00c43-d929-4af3-aad5-ef6b9d394582');
    await tester.runAsync(controller.load);
    final detail = controller.state.detail;
    // ignore: avoid_print
    print(
        'DIAG session=${detail?.title} exercises=${detail?.exercises.length}');
    expect(detail, isNotNull, reason: 'the API returned the session');
    expect(detail!.exercises, isNotEmpty,
        reason: 'the session carries its exercises');

    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: WorkoutDetailScreen(
          assignmentId: 'd0b00c43-d929-4af3-aad5-ef6b9d394582',
          controller: controller,
        ),
      ));
      await Future<void>.delayed(const Duration(seconds: 2));
    });
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/pv-session-page-ar.png'));
  });
}
