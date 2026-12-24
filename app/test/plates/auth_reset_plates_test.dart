// The golden images in this file were made on a developer machine: the
// rasterised text and the Material icons differ between platforms and Flutter
// versions, so a Linux runner compares them against pixels they will never
// match. The tag keeps them out of the CI run, which is about the code, and
// leaves them runnable here with `flutter test`.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../support/images.dart';

/// Plates for the forgot and reset password screens, shot the way the coach app
/// plates are shot: a real phone size (390 x 844 logical at 3x) with the insets a
/// real phone reports (47pt status bar, 34pt home indicator), so a control drawn
/// under the system bars shows up in the picture.
///
/// Record with: flutter test --update-goldens test/plates/auth_reset_plates_test.dart
const _size = Size(390, 844);
const _top = 47.0;
const _bottom = 34.0;
const _dpr = 3.0;

const _client = AppUser(id: 'u1', role: UserRole.client, fullName: 'Mahmoud');

/// Behaves the way the server does: it mails a code, the right code sets the
/// password, a wrong or expired one is refused with the server's own sentence.
class _Server implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {
    if (code != expectedCode) {
      throw const AppException('That code is wrong or has expired.',
          code: 'invalid_code');
    }
  }

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      throw UnimplementedError('no profile save in this test');
  _Server({this.mailFails = false});

  final bool mailFails;
  static const expectedCode = '123456';

  @override
  Future<AppUser?> currentUser() async => null;

  @override
  Future<AppUser> signIn(
          {required String email, required String password}) async =>
      _client;

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async =>
      const SignUpOutcome(user: null, needsConfirmation: true);

  @override
  Future<AppUser> verifyEmail(
          {required String email, required String code}) async =>
      _client;

  @override
  Future<void> resendVerification({required String email}) async {}

  @override
  Future<void> forgotPassword({required String email}) async {
    if (mailFails) {
      throw const AppException(
          'The reset email could not be sent right now. Try again in a few minutes.',
          code: 'email_delivery_failed');
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    if (code != expectedCode) {
      throw const AppException('That reset code is wrong or has expired.',
          code: 'invalid_code');
    }
  }

  @override
  Future<void> signOut() async {}
}

AuthCubit _controller({bool mailFails = false}) {
  final server = _Server(mailFails: mailFails);
  return AuthCubit(
    signIn: SignIn(server),
    signUp: SignUp(server),
    signOut: SignOut(server),
    verifyEmail: VerifyEmail(server),
    resendVerification: ResendVerification(server),
    forgotPassword: ForgotPassword(server),
    verifyResetCode: VerifyResetCode(server),
    resetPassword: ResetPassword(server),
  );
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
    'assets/fonts/BarlowCondensed-700-italic.ttf',
    'assets/fonts/BarlowCondensed-800-italic.ttf',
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
    await _loadFonts();
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = Size(_size.width * _dpr, _size.height * _dpr);
    tester.view.devicePixelRatio = _dpr;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: _top, bottom: _bottom),
            viewPadding: const EdgeInsets.only(top: _top, bottom: _bottom),
          ),
          child: child!,
        ),
        home: screen,
      ),
    );
    await decodeImages(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  Future<void> shoot(WidgetTester tester, String name) => expectLater(
      find.byType(MaterialApp), matchesGoldenFile('deck/$name.png'));

  testWidgets('plate 01 - forgot password, empty', (tester) async {
    await pumpScreen(tester, ResetPasswordScreen(controller: _controller()));
    await shoot(tester, 'reset-01-forgot-empty');
  });

  testWidgets('plate 02 - forgot password, email typed', (tester) async {
    await pumpScreen(tester, ResetPasswordScreen(controller: _controller()));
    await tester.enterText(find.byType(TextField).first, 'mahmoud@fitclub.app');
    await tester.pumpAndSettle();
    await shoot(tester, 'reset-02-forgot-typed');
  });

  Future<void> reachCodeStep(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).first, 'mahmoud@fitclub.app');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send the code'));
    await tester.pumpAndSettle();
  }

  /// The code step, accepted, landing on the new password.
  Future<void> reachPasswordStep(WidgetTester tester) async {
    await reachCodeStep(tester);
    await tester.enterText(find.byType(TextField).at(0), '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }

  testWidgets('plate 03 - reset, the new password and its confirmation',
      (tester) async {
    await pumpScreen(tester, ResetPasswordScreen(controller: _controller()));
    await reachPasswordStep(tester);
    await tester.enterText(find.byType(TextField).at(0), 'Str0ngPassw0rd');
    await tester.enterText(find.byType(TextField).at(1), 'Str0ngPassw0rd');
    await tester.pumpAndSettle();
    await shoot(tester, 'reset-03-filled');
  });

  testWidgets('plate 04 - wrong or expired code', (tester) async {
    await pumpScreen(tester, ResetPasswordScreen(controller: _controller()));
    await reachCodeStep(tester);
    await tester.enterText(find.byType(TextField).at(0), '000000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await shoot(tester, 'reset-04-wrong-code');
  });

  testWidgets('plate 05 - reset succeeded, back at sign in', (tester) async {
    var opened = false;
    var handedOver = '';
    await pumpScreen(
      tester,
      ResetPasswordScreen(
        controller: _controller(),
        handoff: const Duration(seconds: 5),
        onFinished: (email) {
          opened = true;
          handedOver = email;
        },
      ),
    );
    await reachPasswordStep(tester);
    await tester.enterText(find.byType(TextField).at(0), 'Str0ngPassw0rd');
    await tester.enterText(find.byType(TextField).at(1), 'Str0ngPassw0rd');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save the password'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(opened, isFalse,
        reason: 'the confirmation is read before the sign-in form opens');
    await shoot(tester, 'reset-05-signed-in');
    // Drain the handoff timer so the test ends with nothing pending.
    await tester.pump(const Duration(seconds: 6));
    expect(opened, isTrue,
        reason: 'the reset ends by handing the address to the sign-in form');
    expect(handedOver, 'mahmoud@fitclub.app');
  });

  testWidgets('plate 06 - forgot password, Arabic', (tester) async {
    await pumpScreen(tester, ResetPasswordScreen(controller: _controller()),
        locale: const Locale('ar'));
    await shoot(tester, 'reset-06-forgot-arabic');
  });

  testWidgets('plate 07 - sign in with the forgot link, English',
      (tester) async {
    await pumpScreen(tester, SignInScreen(controller: _controller()));
    await shoot(tester, 'reset-07-sign-in-en');
  });

  testWidgets('plate 08 - sign in with the forgot link, Arabic',
      (tester) async {
    await pumpScreen(tester, SignInScreen(controller: _controller()),
        locale: const Locale('ar'));
    await shoot(tester, 'reset-08-sign-in-ar');
  });

  testWidgets('plate 09 - onboarding, the screen before sign-in',
      (tester) async {
    await pumpScreen(tester, const OnboardingScreen());
    await shoot(tester, 'reset-09-onboarding');
  });

  testWidgets('plate 10 - register, reached from sign-in', (tester) async {
    await pumpScreen(tester, RegisterScreen(controller: _controller()));
    await shoot(tester, 'reset-10-register');
  });

  testWidgets('plate 11 - the reset email could not be sent', (tester) async {
    await pumpScreen(
        tester, ResetPasswordScreen(controller: _controller(mailFails: true)));
    await tester.enterText(find.byType(TextField).first, 'mahmoud@fitclub.app');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send the code'));
    await tester.pumpAndSettle();
    await shoot(tester, 'reset-11-mail-failed');
  });
}
