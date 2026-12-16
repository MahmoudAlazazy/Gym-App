// The coach's plans page as the app draws it now, with each tier's review state,
// and the editor with both languages. Real screens, sample tiers, no network.
//
//   flutter test --no-pub tool/plans_review_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/memberships/data/memberships_repository.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_plan.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_subscription.dart';
import 'package:fit_club_coach/features/memberships/presentation/memberships_controller.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/plans_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';

const _plans = <CoachPlan>[
  CoachPlan(
    id: 'p1',
    name: '3 Months',
    nameAr: '٣ شهور',
    priceCents: 120000,
    intervalMonths: 3,
    sessionsPerMonth: 12,
    features: ['12 sessions', 'Weekly follow-up', 'Nutrition plan'],
    featuresAr: ['١٢ حصة', 'متابعة أسبوعية', 'خطة أكل'],
    reviewStatus: 'approved',
  ),
  CoachPlan(
    id: 'p2',
    name: 'Monthly',
    nameAr: 'شهري',
    priceCents: 45000,
    intervalMonths: 1,
    sessionsPerMonth: 4,
    features: ['4 sessions', 'Weekly follow-up'],
    featuresAr: ['٤ حصص', 'متابعة أسبوعية'],
    reviewStatus: 'pending',
  ),
  CoachPlan(
    id: 'p3',
    name: '6 Months',
    nameAr: '٦ شهور',
    priceCents: 220000,
    intervalMonths: 6,
    sessionsPerMonth: 60,
    features: ['60 sessions', 'Weekly follow-up', 'Nutrition plan'],
    featuresAr: ['٦٠ حصة', 'متابعة أسبوعية', 'خطة أكل'],
    reviewStatus: 'rejected',
    reviewNote: 'السعر مش واضح، اكتب السعر النهائي بالجنيه.',
  ),
  CoachPlan(
    id: 'p4',
    name: '12 Months',
    nameAr: '١٢ شهر',
    priceCents: 400000,
    intervalMonths: 12,
    features: ['120 sessions'],
    featuresAr: ['١٢٠ حصة'],
    isActive: false,
  ),
];

class _Repo implements MembershipsRepository {
  const _Repo();
  @override
  Future<List<CoachPlan>> plans() async => _plans;
  @override
  Future<void> savePlan(CoachPlanDraft draft) async {}
  @override
  Future<void> retirePlan(String id) async {}
  @override
  Future<List<CoachSubscription>> subscriptions() async => const [];
  @override
  Future<CoachEarnings> earnings() async => const CoachEarnings();
}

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
  final iconFile =
      File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('the coach plans page with review states', (tester) async {
    tester.view.physicalSize = const Size(824, 1784);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final code in const ['ar', 'en']) {
      final controller = MembershipsController(const _Repo());
      await controller.loadPlans();
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(code),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(code),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: PlansScreen(controller: controller),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-plans-review-$code.png'));
    }
  });
}
