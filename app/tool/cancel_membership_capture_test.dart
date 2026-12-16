// The membership he already holds, and the confirmation that cancelling it.
//
//   flutter test --no-pub tool/meals_capture_test.dart --update-goldens
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/plan/data/datasources/api_week_plan_data_source.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_controller.dart';
import 'package:gym_app/features/memberships/data/datasources/api_membership_data_source.dart';
import 'package:gym_app/features/memberships/data/datasources/api_coach_plans_source.dart';
import 'package:gym_app/features/memberships/data/repositories/membership_repository_impl.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/domain/repositories/membership_repository.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_coach_plans.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_membership_offers.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_detail_screen.dart';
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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the membership he holds, and the cancel confirmation',
      (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    final offers = LoadMembershipOffers(
        MembershipRepositoryImpl(ApiMembershipDataSource(api)));
    final coachPlans = ApiCoachPlansSource(api);
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/prod_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });

    tester.view.physicalSize = const Size(672, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    MembershipOffers? preloaded;
    Map<String, dynamic>? loaded;
    await tester.runAsync(() async {
      final result = await offers();
      preloaded = result;
      loaded = {
        'coach': result.active?.coachId ?? result.coachName,
        'plan': result.active?.planName,
        'id': result.active?.id,
      };
    });
    // ignore: avoid_print
    print('DIAG active=$loaded');
    expect(loaded?['id'], isNotNull,
        reason: 'the account holds a membership with an id');

    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MembershipDetailScreen(
          coachId: loaded!['coach'] as String?,
          coachName: 'Ahmed Shawky',
          loadPlans: LoadCoachPlans(coachPlans),
          // The offers were read from the server above: handing them back keeps
          // the capture about the screen, not about the test's clock.
          loadOffers: LoadMembershipOffers(_FixedOffers(preloaded!)),
          onUploadReceipt: (picked) async => 'x',
          onSubmit: (plan, path) async {},
        ),
      ));
      await Future<void>.delayed(const Duration(seconds: 4));
    });
    await tester.pumpAndSettle();
    // ignore: avoid_print
    print(
        'DIAG card=${find.text('اشتراكك الحالي').evaluate().length} plans=${find.text('3 Months').evaluate().length}');
    expect(find.text('اشتراكك الحالي'), findsOneWidget,
        reason: 'the membership he holds is on the page');
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/pv-cancel-membership-ar.png'));

    // The confirmation, before anything is cancelled.
    await tester.tap(find.text('إلغاء الاشتراك'));
    await tester.pumpAndSettle();
    expect(find.text('تلغي الاشتراك؟'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/pv-cancel-membership-dialog-ar.png'));
  });
}

/// Hands the screen the offers it already has.
class _FixedOffers implements MembershipRepository {
  _FixedOffers(this.offers);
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
