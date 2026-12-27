// The day card with a session on the calendar, as a picture.
//
// The seeded dashboard's demo rows sit on a different fixed day from the clock
// the screens are frozen at, so the dashboard golden cannot show the "next
// session" line. This one hands the card a session that is genuinely ahead.
//
//   flutter test --no-pub tool/home_next_capture_test.dart --update-goldens
import 'dart:io';

import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/home/presentation/widgets/home_overview_card.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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

  testWidgets('the day card, with the next session on it', (tester) async {
    tester.view.physicalSize = const Size(824, 560);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final code in const ['ar', 'en']) {
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(code),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(code),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          backgroundColor: const Color(0xFF050505),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: HomeOverviewCard(
              today: const [],
              minutes: 0,
              next: Assignment(
                id: 'a-2',
                clientId: 'c-2',
                clientName: 'كريم فتحي',
                title: 'Pull Day',
                scheduledFor: DateTime.now().add(const Duration(days: 1, hours: 3)),
                status: 'scheduled',
              ),
              onSchedule: () {},
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-home-next-$code.png'));
    }
  });
}
