// The coach's page with the memberships section, and the tier's own page, as the
// app draws them today. Real screens, a coach's real tiers, no network.
//
//   flutter test --no-pub tool/coach_profile_capture_test.dart --update-goldens
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/repositories/coach_directory_repository.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/domain/repositories/coach_plans_source.dart';
import 'package:gym_app/features/memberships/domain/repositories/membership_repository.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_coach_plans.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_membership_offers.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_detail_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

const _coach = Coach(
  id: 'coach-1',
  displayName: 'Ahmed Shawky',
  headline: 'Strength & Muscle',
  specialty: 'Strength & Muscle',
  bio: 'Strength and muscle building. A demo account for showing the app.',
  yearsExperience: 8,
  rating: 4.6,
  reviewsCount: 17,
  clientsCount: 3,
  sessionsPerWeek: 4,
);

const _plans = <MembershipPlan>[
  MembershipPlan(
      id: 'p1',
      coachId: 'coach-1',
      name: 'Monthly',
      priceMinor: 45000,
      intervalMonths: 1,
      features: ['4 sessions', 'Weekly follow-up']),
  MembershipPlan(
      id: 'p2',
      coachId: 'coach-1',
      name: '3 Months',
      priceMinor: 120000,
      intervalMonths: 3,
      features: ['12 sessions', 'Weekly follow-up', 'Nutrition plan']),
  MembershipPlan(
      id: 'p3',
      coachId: 'coach-1',
      name: 'Premium',
      priceMinor: 200000,
      intervalMonths: 6,
      features: ['30 sessions', 'Weekly follow-up', 'Nutrition plan']),
];

final _held = ActiveMembership(
  id: 'sub-1',
  coachId: 'coach-1',
  planName: '3 Months',
  priceMinor: 120000,
  intervalMonths: 3,
  status: 'active',
  renewsOn: DateTime(2027, 3, 15),
  coachName: 'Ahmed Shawky',
);

class _Plans implements CoachPlansSource {
  const _Plans(this.plans);
  final List<MembershipPlan> plans;
  @override
  Future<List<MembershipPlan>> plansFor(String coachId) async => plans;
}

class _Offers implements MembershipRepository {
  _Offers(this.offers);
  final MembershipOffers offers;
  @override
  Future<MembershipOffers> load() async => offers;
  @override
  Future<void> cancel(String id) async {}
  @override
  Future<void> submit(
      {required MembershipPlan plan, required String receiptPath}) async {}
  @override
  Future<String> uploadReceipt(
          {required Uint8List bytes, required String extension}) async =>
      'x';
}

class _Directory implements CoachDirectoryRepository {
  const _Directory();
  @override
  Future<List<Coach>> listed(
          {String? query, String? specialty, int limit = 50}) async =>
      const [_coach];
  @override
  Future<Coach?> byId(String id) async => _coach;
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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('the coach page and a tier page, both languages', (tester) async {
    // Tall enough for the whole page: the fixed button sits at the bottom of the
    // frame and no tier is cut off behind it.
    tester.view.physicalSize = const Size(824, 2440);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Future<void> shot(String name, Widget home) async {
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(name),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(name.endsWith('-en.png') ? 'en' : 'ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: home,
      ));
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          final image = element.widget as Image;
          await precacheImage(image.image, element)
              .timeout(const Duration(seconds: 10), onTimeout: () {})
              .catchError((Object _) {});
        }
      });
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name'));
    }

    Widget profile({ActiveMembership? active}) => CoachProfileScreen(
          coach: _coach,
          photoAsset: 'assets/images/coach1.jpg',
          loadPlans: const LoadCoachPlans(_Plans(_plans)),
          loadOffers: LoadMembershipOffers(
              _Offers(MembershipOffers(plans: _plans, active: active))),
          onContinue: (_, __) {},
        );

    Widget detail({bool held = false}) => MembershipDetailScreen(
          coachId: 'coach-1',
          coachName: 'Ahmed Shawky',
          loadPlans: const LoadCoachPlans(_Plans(_plans)),
          loadCoach: const LoadCoach(_Directory()),
          initialPlanId: 'p2',
          loadOffers: LoadMembershipOffers(_Offers(
              MembershipOffers(plans: _plans, active: held ? _held : null))),
          onPickDocument: () async => null,
          onUploadReceipt: (picked) async => 'x',
          onSubmit: (plan, path) async {},
        );

    // The picture the share button hands out: the whole page, drawn off screen
    // at its own height. This is the same widget the share reads.
    tester.view.physicalSize = const Size(780, 3000);
    for (final code in const ['ar', 'en']) {
      await shot(
        'pv-coach-share-$code.png',
        CoachProfileScreen(
          coach: _coach,
          photoAsset: 'assets/images/coach1.jpg',
          capture: true,
          captureKey: GlobalKey(),
          initialPlans: _plans,
          initialSelected: 1,
        ),
      );
    }
    tester.view.physicalSize = const Size(824, 2440);

    for (final code in const ['ar', 'en']) {
      await shot('pv-coach-memberships-$code.png', profile());
      await shot('pv-coach-memberships-held-$code.png', profile(active: _held));
      await shot('pv-tier-detail-$code.png', detail());
      await shot('pv-tier-detail-held-$code.png', detail(held: true));
    }
  });
}
