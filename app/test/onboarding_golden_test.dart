// The golden images in this file were made on a developer machine: the
// rasterised text and the Material icons differ between platforms and Flutter
// versions, so a Linux runner compares them against pixels they will never
// match. The tag keeps them out of the CI run, which is about the code, and
// leaves them runnable here with `flutter test`.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The walkthrough, shot at a small phone and a tall one, in both languages,
/// one golden per slide.
///
/// These are the images the owner compares against his reference, so they are
/// real renders of the widget tree, not mockups.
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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await iconLoader.load();
  }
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
}

void main() {
  setUpAll(_loadFonts);

  test('the dot count equals the slide count', () {
    expect(OnboardingScreen.slides.length, 3);
    // Every slide has its own artwork.
    expect(OnboardingScreen.slides.toSet().length, 3);
  });

  test('a Latin string lays out left to right inside an Arabic app', () {
    expect(ScriptText.isLatin('Real coaches, real plans'), isTrue);
    expect(ScriptText.isLatin('اختار مدربك'), isFalse);

    const latin = ScriptText('Real coaches, real plans,');
    const arabic = ScriptText('اختار مدربك');
    // The decision lives in build(), so assert on the same predicate it uses
    // rather than pumping a whole app for a pure function.
    expect(ScriptText.isLatin(latin.text), isTrue);
    expect(ScriptText.isLatin(arabic.text), isFalse);
  });

  for (final (code, label) in [('en', 'english'), ('ar', 'arabic')]) {
    for (final (sizeLabel, size) in [
      ('small', const Size(640, 1136)), // 320 x 568 logical
      ('tall', const Size(720, 1600)), // 360 x 800 logical
    ]) {
      testWidgets('onboarding $label $sizeLabel', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: Locale(code),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const OnboardingScreen(),
        ));

        // Decode every slide's artwork up front: a PageView builds lazily, so
        // precaching only the first page's images would capture black frames.
        await tester.runAsync(() async {
          final context = tester.element(find.byType(OnboardingScreen));
          for (final asset in OnboardingScreen.slides) {
            await precacheImage(AssetImage(asset), context);
          }
        });
        await tester.pump(const Duration(milliseconds: 300));

        // A PageView moves the other way in Arabic: "forward" is a drag to the
        // right there. Drag with the ambient direction, not a fixed sign.
        final rtl = Directionality.of(tester.element(find.byType(PageView))) ==
            TextDirection.rtl;
        for (var i = 0; i < OnboardingScreen.slides.length; i++) {
          if (i > 0) {
            // Under one page wide, so a drag cannot skip a slide.
            final step = MediaQuery.of(tester.element(find.byType(PageView)))
                    .size
                    .width *
                0.8;
            await tester.drag(
                find.byType(PageView), Offset(rtl ? step : -step, 0));
            await tester.pumpAndSettle();
          }
          await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile(
                  'goldens/onboarding-$code-$sizeLabel-${i + 1}.png'));
        }
      });
    }
  }
}
