// A failed read is not an empty directory: the screen says so and offers the
// retry, and the retry brings the coaches back.
//
//   flutter test --no-pub tool/coaches_error_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/constants/coach_defaults.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/repositories/coach_directory_repository.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/coaches_controller.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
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
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

/// The first read fails the way a cold instance fails, the second answers.
class _Flaky implements CoachDirectoryRepository {
  int calls = 0;

  static const _coaches = [
    Coach(
        id: 'coach-1',
        displayName: 'Ahmed Shawky',
        headline: 'Strength & Muscle',
        specialty: 'Strength',
        yearsExperience: 8,
        rating: 4.9,
        reviewsCount: 128,
        clientsCount: 42,
        priceMinor: 150000),
  ];

  @override
  Future<List<Coach>> listed(
      {String? query, String? specialty, int limit = 50}) async {
    calls++;
    if (calls == 1) {
      throw const AppException('The server took too long to answer.',
          code: 'timeout');
    }
    return _coaches;
  }

  @override
  Future<Coach?> byId(String id) async => _coaches.first;
}

/// The card paints the bundled coach artwork as a background image, and a test
/// renderer decodes no image it was not asked to. Without this the card's photo
/// half comes out empty and the capture lies about the screen.
Future<void> _settleWithArtwork(WidgetTester tester) async {
  await tester.runAsync(() async {
    await precacheImage(
        CoachDefaults.defaultPhoto, tester.element(find.byType(CoachesScreen)));
  });
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('a failed read says so, and the retry brings the coaches',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    // The screen starts the read itself, so the first call it makes is the
    // one that fails.
    final controller = CoachesController(LoadCoaches(_Flaky()));

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: CoachesScreen(controller: controller),
    ));
    await tester.pumpAndSettle();
    await _settleWithArtwork(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/coaches-error-ar.png'));

    await tester.tap(find.text(AppLocalizations.of(
            tester.element(find.byType(CoachesScreen)))
        .retry));
    await tester.pumpAndSettle();
    await _settleWithArtwork(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/coaches-retried-ar.png'));
  });
}
