// The coach's New Meal screen, English and Arabic, at real phone width.
//
//   flutter test --no-pub tool/new_meal_capture_test.dart --update-goldens
import 'dart:io';

import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_editor_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/material_icon_font.dart';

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
    'assets/fonts/BarlowCondensed-700-italic.ttf',
    'assets/fonts/BarlowCondensed-800-italic.ttf',
  ]);
  final iconFile = materialIconFont();
  if (iconFile != null) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Future<void> _shoot(WidgetTester tester, String name, Locale locale,
    {double height = 1456}) async {
  tester.view.physicalSize = Size(728, height);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);

  final backend = DemoBackend(at: DateTime(2026, 12, 14, 18, 30));
  await tester.pumpWidget(AppScope.demo(
    backend: backend,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: MealEditorScreen(repository: backend),
    ),
  ));
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    for (final asset in const ['assets/images/meal_dish.jpg']) {
      await precacheImage(
          AssetImage(asset), tester.element(find.byType(MaterialApp)));
    }
  });
  await tester.pumpAndSettle();
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  if (height < 2000) {
    tester.view.physicalSize = const Size(728, 2600);
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name-full.png'));
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 2));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('new meal, English', (tester) async {
    await _shoot(tester, 'new-meal-en', const Locale('en'));
  });

  testWidgets('new meal, Arabic', (tester) async {
    await _shoot(tester, 'new-meal-ar', const Locale('ar'));
  });
}
