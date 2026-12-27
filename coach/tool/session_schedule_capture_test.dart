// The schedule-a-session screen as built, in both languages.
//
//   flutter test --no-pub tool/session_schedule_capture_test.dart --update-goldens
import 'dart:io';

import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/utils/app_clock.dart';
import 'package:fit_club_coach/features/sessions/presentation/screens/session_schedule_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _moment = DateTime(2026, 12, 21, 9, 30);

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
  final iconFile = File([
    '/workspace/flutter-sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ].firstWhere((p) => File(p).existsSync(),
      orElse: () =>
          '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'));
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

void main() {
  setUpAll(_loadFonts);
  setUp(() => AppClock.freeze(_moment));
  tearDown(AppClock.unfreeze);

  testWidgets('the schedule-a-session screen, as built', (tester) async {
    tester.view.physicalSize = const Size(824, 1784);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final code in const ['ar', 'en']) {
      final backend = DemoBackend(instant: true, at: _moment);
      await tester.pumpWidget(AppScope(
        coach: backend,
        application: backend,
        clients: backend,
        programs: backend,
        sessions: backend,
        assignments: backend,
        meals: backend,
        barcode: backend,
        chat: backend,
        demo: true,
        child: MaterialApp(
          key: ValueKey(code),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: Locale(code),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SessionScheduleScreen(),
        ),
      ));
      await tester.pumpAndSettle();

      // A client and a template picked, so the picture shows the screen with a
      // decision on it and not only its empty state.
      await tester.tap(find.text('أحمد سيد'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(code == 'ar' ? 'تغيير' : 'Change'));
      await tester.pumpAndSettle();
      // The first template in the sheet, after the "no workout" row.
      final rows = find.descendant(
          of: find.byType(BottomSheet), matching: find.byType(InkWell));
      await tester.tap(rows.at(1));
      await tester.pumpAndSettle();

      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-session-schedule-$code.png'));
    }
  });
}
