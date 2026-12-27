@Tags(['golden'])
library;

import 'package:fit_club_coach/core/i18n/count_label.dart';
import 'package:fit_club_coach/core/ui/theme/app_colors.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/ui/theme/app_typography.dart';
import 'package:fit_club_coach/core/ui/widgets/script_text.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/frozen_clock.dart';

/// Every counting branch on one screen: 0, 1, 2, 3 and 11 for each counted
/// noun the coach sees, so a wrong form is visible rather than argued about.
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
}

void main() {
  freezeClock();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('every count form', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) {
            final l = AppLocalizations.of(context);
            const counts = [0, 1, 2, 3, 11];
            Widget section(String label, String Function(int) phrase) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScriptText(label,
                          style: AppTypography.label.copyWith(
                              fontSize: 12, color: AppColors.red)),
                      const SizedBox(height: 6),
                      for (final count in counts)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 34,
                                child: ScriptText('$count',
                                    style: AppTypography.title.copyWith(fontSize: 14)),
                              ),
                              Expanded(
                                child: ScriptText(phrase(count),
                                    style: AppTypography.subtitle.copyWith(fontSize: 13)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );

            return Scaffold(
              backgroundColor: AppColors.background,
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      section('العميل النشط', (c) => CountLabel.clients(l, c)),
                      section('جلسة النهاردة', (c) => CountLabel.sessionsToday(l, c)),
                      section('رسالة جديدة', (c) => CountLabel.newMessages(l, c)),
                      section('وجبة في المكتبة', (c) => CountLabel.mealsInLibrary(l, c)),
                      section('جلسات الأسبوع', (c) => CountLabel.sessionsThisWeek(l, c)),
                      section('رسائل غير مقروءة', (c) => CountLabel.unread(l, c)),
                      section('أسابيع البرنامج', (c) => CountLabel.weeks(l, c)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/count-forms.png'));
  });
}
