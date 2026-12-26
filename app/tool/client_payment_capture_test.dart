// The client's payment screen, rendered by Flutter from the patched source.
//
//   flutter test --no-pub tool/client_payment_capture_test.dart --update-goldens
//
// The screen is the real ClientPlansScreen from the app; only the API source is
// replaced, so the picture is what the app draws and the numbers are sample
// plans, not the club's.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/memberships/data/datasources/api_client_plan_source.dart';
import 'package:gym_app/features/memberships/domain/entities/client_plan_access.dart';
import 'package:gym_app/features/memberships/presentation/screens/client_plans_screen.dart';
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
  final iconFile = File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

/// The API's own answer, shaped like the live one, with sample plans.
Map<String, dynamic> _samplePage() => {
      'access': {
        'hasCoach': false,
        'hasPlan': false,
        'allowed': true,
        'requiresPlan': false,
        'trialDays': 14,
        'trial': {
          'startedAt': '2026-12-20T09:00:00.000Z',
          'endsAt': '2027-01-03T09:00:00.000Z',
          'daysLeft': 8,
          'active': true,
        },
      },
      'trial_days': 14,
      'plans': [
        {
          'id': '11111111-1111-4111-8111-111111111111',
          'name': 'Monthly',
          'name_ar': 'خطة شهرية',
          'price_cents': 50000,
          'interval_months': 1,
          'features': ['Full workout library', 'Weekly check-in'],
          'features_ar': ['كل التمارين', 'متابعة أسبوعية'],
        },
        {
          'id': '22222222-2222-4222-8222-222222222222',
          'name': '3 months',
          'name_ar': 'خطة ٣ شهور',
          'price_cents': 120000,
          'interval_months': 3,
          'features': ['Full workout library', 'Weekly check-in', 'Nutrition plan'],
          'features_ar': ['كل التمارين', 'متابعة أسبوعية', 'خطة تغذية'],
        },
      ],
      'payment_destinations': [
        {'kind': 'vodafone_cash', 'label': 'Vodafone Cash', 'value': '01000000000'},
        {'kind': 'instapay', 'label': 'InstaPay', 'value': 'name@instapay'},
        {'kind': 'bank', 'label': 'Bank account', 'value': '0xxxxxxxxx'},
      ],
    };

class _SampleSource extends ApiClientPlanSource {
  _SampleSource()
      : super(ApiClient(
          tokenStore: InMemoryTokenStore(),
          baseUrl: 'https://fitclub-api-9nnt.onrender.com',
        ));

  @override
  Future<ClientPlanPage> read() async => ClientPlanPage.fromJson(_samplePage());

  @override
  Future<ClientPlanPage> subscribe(String planId) async => ClientPlanPage.fromJson(_samplePage());
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('client payment screen, both languages', (tester) async {
    tester.view.physicalSize = const Size(672, 1500);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const ['ar', 'en']) {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ClientPlansScreen(source: _SampleSource()),
      ));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/client-payment-$locale.png'),
      );
    }
  });
}
