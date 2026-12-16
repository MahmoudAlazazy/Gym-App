// Captures of the All screens index after the client-only trim.
//
// The shipped ScreenIndexScreen, real localisations, real fonts, at phone
// size, in both languages:
//
//   flutter test tool/index_preview_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/screen_index_screen.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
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

Future<void> _shoot(WidgetTester tester, String name, Widget screen,
    {String locale = 'en', double height = 1456}) async {
  tester.view.physicalSize = Size(672, height);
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

  testWidgets('the All screens index, client screens only', (tester) async {
    await _shoot(tester, 'pv-index-ar', const ScreenIndexScreen(),
        locale: 'ar');
    await _shoot(tester, 'pv-index-en', const ScreenIndexScreen());
  });

  // The list is longer than a phone, so one capture tall enough to hold every
  // row, in both languages, shows the whole index at once.
  testWidgets('the whole index in one frame', (tester) async {
    await _shoot(tester, 'pv-index-ar-full', const ScreenIndexScreen(),
        locale: 'ar', height: 3600);
    await _shoot(tester, 'pv-index-en-full', const ScreenIndexScreen(),
        height: 3600);
  });
}
