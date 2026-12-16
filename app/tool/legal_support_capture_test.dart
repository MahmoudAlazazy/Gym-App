// The support page, the two legal drafts, and the clear-data confirmation.
//
//   flutter test --no-pub tool/legal_support_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/legal/presentation/screens/legal_document_screen.dart';
import 'package:gym_app/features/memberships/data/datasources/api_membership_data_source.dart';
import 'package:gym_app/features/memberships/data/repositories/membership_repository_impl.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_membership_offers.dart';
import 'package:gym_app/features/profile/presentation/profile_controller.dart';
import 'package:gym_app/features/profile/presentation/screens/profile_menu_screen.dart';
import 'package:gym_app/features/support/presentation/screens/support_screen.dart';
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

/// The real account, loaded from the live API, retried across a cold start: a
/// header with no name in it is a capture that lies about the screen.
Future<ProfileController> _liveProfile(WidgetTester tester) async {
  final tokens = InMemoryTokenStore();
  final api = ApiClient(
      tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
  await tester.runAsync(() async {
    await tokens.save(
        accessToken: File('/tmp/prod_tok.txt').readAsStringSync().trim(),
        refreshToken: 'unused');
  });
  final controller = ProfileController(
    loadCurrentUser:
        LoadCurrentUser(AuthRepositoryImpl(AuthApiDataSource(api, tokens))),
    loadOffers: LoadMembershipOffers(
        MembershipRepositoryImpl(ApiMembershipDataSource(api))),
  );
  await tester.runAsync(() async {
    for (var attempt = 0;
        attempt < 5 && (controller.name ?? '').isEmpty;
        attempt++) {
      if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 4));
      await controller.load();
    }
  });
  expect(controller.name, isNotNull);
  expect(controller.name, isNotEmpty,
      reason: 'the live profile did not load; the header would be blank');
  return controller;
}

Widget _app(Locale locale, Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: home,
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The real API, not the test binding's blanket 400.
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('support, the legal drafts and the clear-data confirmation',
      (tester) async {
    tester.view.physicalSize = const Size(672, 3000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final controller = await _liveProfile(tester);

    for (final locale in const [Locale('ar'), Locale('en')]) {
      final code = locale.languageCode;
      final t = await AppLocalizations.delegate.load(locale);

      await tester
          .pumpWidget(_app(locale, SupportScreen(onMessageCoach: () {})));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-support-$code.png'));

      await tester.pumpWidget(_app(
          locale, LegalDocumentScreen(title: t.termsTitle, body: t.termsBody)));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-terms-$code.png'));

      await tester.pumpWidget(_app(locale,
          LegalDocumentScreen(title: t.privacyTitle, body: t.privacyBody)));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-privacy-$code.png'));

      // The profile with the new section, and the confirmation it opens.
      await tester.pumpWidget(_app(
        locale,
        ProfileMenuScreen(
          controller: controller,
          onOpenInfo: () {},
          onOpenTargets: () {},
          onOpenPushDay: () {},
          onOpenWorkoutPlan: () {},
          onOpenMeals: () {},
          onOpenExerciseBrowse: () {},
          onOpenFormCheck: () {},
          onOpenCredits: () {},
          onOpenCoachChat: () {},
          onOpenMembership: () {},
          onOpenNotifications: () {},
          onOpenSupport: () {},
          onOpenTerms: () {},
          onOpenPrivacy: () {},
          onOpenLicenses: () {},
          onClearData: () async {},
          onSignOut: () async {},
        ),
      ));
      await tester.pumpAndSettle();
      // The whole page, so the new section and the danger zone are both in it.
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-profile-full-$code.png'));
      // The row itself, so the tap cannot land on the label and miss the
      // gesture that opens the confirmation.
      final clearRow = find
          .ancestor(
              of: find.text(t.profileClearData),
              matching: find.byType(GestureDetector))
          .first;
      await tester.ensureVisible(clearRow);
      await tester.pumpAndSettle();
      await tester.tap(clearRow);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget,
          reason: 'the clear-data confirmation did not open');
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-clear-confirm-$code.png'));
      // Closed again: a dialog left open from one locale keeps its barrier over
      // the next one and eats the tap.
      await tester.tap(find.text(t.cancel));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    }
  });
}
