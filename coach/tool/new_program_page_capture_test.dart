// The coach's page for writing a training program, captured as it ships.
//
//   flutter test --no-pub tool/new_program_page_capture_test.dart --update-goldens
//
// No mockup and no design here: this pumps the real NewProgramScreen against the
// demo backend, exactly as the app opens it.
import 'dart:io';

import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/new_program_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/material_icon_font.dart';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(
          Future.value(ByteData.view(File(path).readAsBytesSync().buffer)));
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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  Future<void> shoot(WidgetTester tester, String name, Size physical,
      {Locale locale = const Locale('ar'),
      Future<void> Function()? fill}) async {
    tester.view.physicalSize = physical;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope.demo(
      backend: DemoBackend(instant: true),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const NewProgramScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    if (fill != null) {
      await fill();
      await tester.pumpAndSettle();
    }
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('mockups/$name.png'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
  }

  // A real phone, so the picture is the page as he sees it, not a poster.
  testWidgets('new program, as it opens', (tester) async {
    await shoot(tester, 'coach-new-program', const Size(1080, 2340));
  });

  testWidgets('new program, scrolled to the days', (tester) async {
    await shoot(tester, 'coach-new-program-days', const Size(1080, 2340),
        fill: () async {
      await tester.enterText(find.byType(TextField).first, 'تضخيم ٤ أسابيع');
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    });
  });
}
