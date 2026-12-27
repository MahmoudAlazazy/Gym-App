@Tags(['golden'])
library;

// The two coach-app flows, shot from the real widget tree.
//
// These are not drawings: every frame is the screen the app builds, at the app's
// phone width, in Arabic, with the app's own fonts. Run with
//   flutter test --update-goldens test/coach_flows_render_test.dart
// and the PNGs land in test/flows/, where they are stitched into one image per
// flow.
import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/ui/widgets/primary_button.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/coach_reset_password_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/account_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_success_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_verify_email_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';
import 'support/material_icon_font.dart';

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

  final iconFile = materialIconFont();
  if (iconFile != null) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

final DateTime _fixedNow = DateTime(2026, 12, 14, 18, 30);

void main() {
  freezeClock();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  Future<void> pump(WidgetTester tester, Widget screen, {DemoBackend? backend}) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope.demo(
        backend: backend ?? DemoBackend(instant: true, at: _fixedNow),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: screen,
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        final widget = element.widget as Image;
        await precacheImage(widget.image, element);
      }
    });
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> shot(WidgetTester tester, String name) => expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('flows/$name.png'),
      );

  testWidgets('registration flow', (tester) async {
    await pump(tester, AccountScreen(onContinue: (_, __) {}, onSignIn: () {}));
    await tester.enterText(find.byType(TextField).at(0), 'coach@fitclub.app');
    await tester.enterText(find.byType(TextField).at(1), 'secret1');
    await tester.pumpAndSettle();
    await shot(tester, 'reg-1-account');

    await pump(tester, CoachRegistrationScreen(onSubmit: (_) {}));
    await shot(tester, 'reg-2-application');

    await pump(
      tester,
      CoachVerifyEmailScreen(
        email: 'coach@fitclub.app',
        onVerify: (_) async => true,
        onResend: () async {},
        onSignIn: () {},
      ),
    );
    await tester.enterText(find.byType(TextField).at(0), '123456');
    await tester.pumpAndSettle();
    await shot(tester, 'reg-3-code');

    await pump(tester, CoachRegistrationSuccessScreen(onGoToLogin: () {}));
    await shot(tester, 'reg-4-done');
  });

  testWidgets('forgot password flow', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final session = SessionCubit(demo);
    await pump(
      tester,
      CoachResetPasswordScreen(session: session, handoff: const Duration(seconds: 3)),
      backend: demo,
    );
    await tester.enterText(find.byType(TextField).at(0), 'coach@fitclub.app');
    await tester.pumpAndSettle();
    await shot(tester, 'reset-1-email');

    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '123456');
    await tester.pumpAndSettle();
    await shot(tester, 'reset-2-code');

    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'secret1');
    await tester.enterText(find.byType(TextField).at(1), 'secret1');
    await tester.pumpAndSettle();
    await shot(tester, 'reset-3-password');

    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    await shot(tester, 'reset-4-changed');
    // Let the confirmation hand-off fire so no timer outlives the test.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
