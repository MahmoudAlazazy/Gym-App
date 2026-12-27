// The client app in the order a new person meets it: the splash, the three
// walkthrough slides, sign in, register, the password reset, the email code, the
// questionnaire, and the home dashboard. Offline and fixed, so the pictures show
// the shipped screens and nothing else.
//
//   flutter test --no-pub tool/client_flow_batch1_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:gym_app/features/home/presentation/home_cubit.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/onboarding/presentation/questionnaire_flow.dart';
import 'package:gym_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/splash_screen.dart';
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
  for (final path in [
    '/workspace/flutter-sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]) {
    final iconFile = File(path);
    if (!iconFile.existsSync()) continue;
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
    break;
  }
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  await tester.pumpAndSettle();
  // An image asset decodes off the frame: give it real time, then draw it.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

Future<void> _shoot(WidgetTester tester, String name) async {
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/batch1-$name.png'));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('01 splash', (tester) async {
    await _pump(tester, const SplashScreen());
    await _shoot(tester, '01-splash-ar');
  });

  testWidgets('02 walkthrough 1', (tester) async {
    await _pump(tester, const OnboardingScreen(initialSlide: 0));
    await _shoot(tester, '02-walkthrough-1-ar');
  });

  testWidgets('03 walkthrough 2', (tester) async {
    await _pump(tester, const OnboardingScreen(initialSlide: 1));
    await _shoot(tester, '03-walkthrough-2-ar');
  });

  testWidgets('04 walkthrough 3', (tester) async {
    await _pump(tester, const OnboardingScreen(initialSlide: 2));
    await _shoot(tester, '04-walkthrough-3-ar');
  });

  testWidgets('05 sign in', (tester) async {
    await _pump(tester, const SignInScreen());
    await _shoot(tester, '05-sign-in-ar');
  });

  testWidgets('06 register', (tester) async {
    await _pump(tester, const RegisterScreen());
    await _shoot(tester, '06-register-ar');
  });

  testWidgets('07 password reset', (tester) async {
    await _pump(tester, const ResetPasswordScreen());
    await _shoot(tester, '07-password-reset-ar');
  });

  testWidgets('08 email code', (tester) async {
    await _pump(tester, const VerifyEmailScreen());
    await _shoot(tester, '08-email-code-ar');
  });

  testWidgets('09 questionnaire', (tester) async {
    await _pump(tester, const QuestionnaireFlow());
    await _shoot(tester, '09-questionnaire-ar');
  });

  testWidgets('11 the coaches directory', (tester) async {
    await _pump(tester, const CoachesScreen());
    await _shoot(tester, '11-coaches-ar');
  });

  testWidgets('10 home', (tester) async {
    await _pump(tester, HomeScreen(controller: HomeCubit(null)));
    await _shoot(tester, '10-home-ar');
  });
}
