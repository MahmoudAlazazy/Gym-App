// The grouped profile page, live, and the details page opened from its first row.
//
//   flutter test --no-pub tool/profile_menu_capture_test.dart --update-goldens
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
import 'package:gym_app/features/memberships/data/datasources/api_membership_data_source.dart';
import 'package:gym_app/features/memberships/data/repositories/membership_repository_impl.dart';
import 'package:gym_app/features/memberships/domain/usecases/load_membership_offers.dart';
import 'package:gym_app/features/profile/presentation/profile_controller.dart';
import 'package:gym_app/features/profile/presentation/screens/profile_menu_screen.dart';
import 'package:gym_app/features/profile/presentation/screens/profile_screen.dart';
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

  testWidgets('profile menu and the details page behind its first row',
      (tester) async {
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

    tester.view.physicalSize = const Size(672, 2000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final locale in const ['ar', 'en']) {
      await tester.runAsync(() async {
        for (var attempt = 0;
            attempt < 5 && (controller.name ?? '').isEmpty;
            attempt++) {
          if (attempt > 0)
            await Future<void>.delayed(const Duration(seconds: 4));
          await controller.load();
        }
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: Locale(locale),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ProfileMenuScreen(
            controller: controller,
            onOpenInfo: () =>
                Navigator.of(tester.element(find.byType(ProfileMenuScreen)))
                    .push(MaterialPageRoute(
              builder: (_) =>
                  ProfileScreen(controller: controller, onSignOut: () async {}),
            )),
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
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      await tester.pumpAndSettle();
      // Never capture a header with no name in it: that is a capture that
      // failed to load, not the screen.
      expect(controller.name, isNotEmpty,
          reason: 'the live profile did not load; the header would be blank');
      expect(controller.coachName, isNotEmpty,
          reason:
              'the live membership did not load; the coach line would be missing');
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/pv-profile-menu-$locale.png'));

      if (locale == 'ar') {
        // The first row, tapped, so the page behind it is the shipped one.
        await tester.tap(find.text('بياناتي'));
        await tester.pumpAndSettle();
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/pv-profile-info-opened-ar.png'));
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(seconds: 21));
  });
}
