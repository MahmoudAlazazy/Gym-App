// Preview for approval: the coach card's shape carried to the other lists.
// Nothing here is wired into the app; it draws the proposal so the shape can be
// accepted or changed before any screen is touched.
//
//   flutter test --no-pub tool/cards_language_preview_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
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

/// The proposal in one widget: a picture or an icon on the side, the name, the
/// line that says what it is, the line of numbers, and the action on the corner.
class PreviewCard extends StatelessWidget {
  const PreviewCard({
    super.key,
    required this.title,
    required this.line,
    this.numbers,
    this.time,
    required this.action,
    this.asset,
    this.icon,
  });

  final String title;
  final String line;
  /// The line of numbers, under the description. Null leaves it out.
  final String? numbers;

  /// A time, on its own line under the description, the way a notification
  /// says when it happened. Null leaves it out.
  final String? time;
  final String action;
  final String? asset;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final side = SizedBox(
      width: 104,
      height: 140,
      child: asset != null
          ? Image.asset(asset!, fit: BoxFit.cover)
          : ColoredBox(
              color: AppColors.surfaceAlt,
              child: Center(
                  child: Icon(icon, size: 30, color: AppColors.textSecondary)),
            ),
    );
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          side,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScriptText(title,
                      maxLines: 2,
                      style: AppTypography.title
                          .copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  // Two lines, and the copy is short enough to sit inside
                  // them: a description is never cut mid-sentence.
                  ScriptText(line,
                      maxLines: 2,
                      style: AppTypography.subtitle.copyWith(
                          fontSize: 12.5, height: 1.25)),
                  if (time != null) ...[
                    const SizedBox(height: 6),
                    ScriptText(time!,
                        maxLines: 1,
                        style: AppTypography.label.copyWith(
                            fontSize: 11.5, color: AppColors.textSecondary)),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: numbers == null
                            ? const SizedBox.shrink()
                            : ScriptText(numbers!,
                                maxLines: 2,
                                style: AppTypography.title.copyWith(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(action,
                            style: AppTypography.label.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the card shape on the library and the notifications',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Future<void> shoot(String name, Widget screen, String locale) async {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: KeyedSubtree(key: ValueKey('$name-$locale'), child: screen),
      ));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold));
      for (final asset in ['ex1.jpg', 'ex2.jpg', 'ex3.jpg']) {
        await tester.runAsync(
            () => precacheImage(AssetImage('assets/images/$asset'), context));
      }
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name-$locale.png'));
    }

    Widget page(String title, List<Widget> cards) => Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 52, 16, 24),
              children: [
                Text(title,
                    style: AppTypography.screenTitle
                        .copyWith(fontSize: 34, height: 0.95)),
                const SizedBox(height: 18),
                for (final c in cards) ...[c, const SizedBox(height: 12)],
              ],
            ),
          ),
        );

    for (final locale in ['ar', 'en']) {
      final ar = locale == 'ar';
      await shoot(
          'pv-cards-library',
          page(ar ? 'المكتبة' : 'LIBRARY', [
            PreviewCard(
                asset: 'assets/images/ex1.jpg',
                title: ar ? 'بنش برس بالدمبل' : 'Dumbbell bench press',
                line: ar ? 'الصدر · دمبل' : 'Chest · Dumbbell',
                numbers: ar ? '4 مجموعات، 12 عدة' : '4 sets, 12 reps',
                action: ar ? 'عرض' : 'View'),
            PreviewCard(
                asset: 'assets/images/ex2.jpg',
                title: ar ? 'سكوات بالبار' : 'Barbell squat',
                line: ar ? 'الأرجل · بار' : 'Legs · Barbell',
                numbers: ar ? '3 مجموعات، 10 عدة' : '3 sets, 10 reps',
                action: ar ? 'عرض' : 'View'),
            PreviewCard(
                asset: 'assets/images/ex3.jpg',
                title: ar ? 'سحب علوي' : 'Lat pulldown',
                line: ar ? 'الظهر · كابل' : 'Back · Cable',
                numbers: ar ? '4 مجموعات، 12 عدة' : '4 sets, 12 reps',
                action: ar ? 'عرض' : 'View'),
          ]),
          locale);
      await shoot(
          'pv-cards-notifications',
          page(ar ? 'الإشعارات' : 'NOTIFICATIONS', [
            PreviewCard(
                icon: Icons.assignment_turned_in_outlined,
                title: ar
                    ? 'خطة جديدة من أحمد شوقي'
                    : 'New plan from Ahmed Shawky',
                line: ar
                    ? 'خطة الأسبوع جاهزة، ابدأ من يوم النهاردة'
                    : 'Your week is ready. Start with today',
                time: ar ? 'من 3 ساعات' : '3 hours ago',
                action: ar ? 'عرض' : 'View'),
            PreviewCard(
                icon: Icons.verified_outlined,
                title: ar ? 'تم اعتماد باقتك' : 'Your tier was approved',
                line: ar
                    ? 'الباقة الشهرية بقت متاحة للعملاء'
                    : 'The monthly tier is live for clients',
                time: ar ? 'امبارح' : 'Yesterday',
                action: ar ? 'عرض' : 'View'),
          ]),
          locale);
    }
  });
}
