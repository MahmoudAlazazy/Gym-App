// The coach's payment destinations, rendered by Flutter from the patched source.
//
//   flutter test --no-pub tool/coach_payment_capture_test.dart --update-goldens
//
// The widget is the real PaymentDestinationsList the registration screen draws
// above the receipt upload. Sample numbers, so the club's own are not published.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/widgets/payment_destinations.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';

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
  final iconFile = File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('coach payment destinations, both languages', (tester) async {
    tester.view.physicalSize = const Size(672, 900);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    const destinations = [
      PaymentDestination(kind: 'vodafone_cash', label: 'فودافون كاش', value: '01000000000'),
      PaymentDestination(kind: 'instapay', label: 'إنستاباي', value: 'name@instapay'),
      PaymentDestination(kind: 'bank', label: 'حساب بنكي', value: '0xxxxxxxxx'),
    ];

    for (final locale in const ['ar', 'en']) {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SizedBox(height: 8),
                  PaymentDestinationsList(destinations: destinations),
                ],
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/coach-payment-$locale.png'),
      );
    }
  });
}
