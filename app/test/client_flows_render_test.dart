@Tags(['golden'])
library;

// The two client-app flows, shot from the real widget tree.
//
// These are not drawings: every frame is the screen the app builds, at the app's
// phone width, in Arabic, with the app's own fonts. Run with
//   flutter test --update-goldens test/client_flows_render_test.dart
// and the PNGs land in test/flows/, where they are stitched into one image per
// flow.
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
import 'package:gym_app/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:gym_app/features/onboarding/presentation/screens/journey_screens.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'support/images.dart';

const _client = AppUser(id: 'u1', role: UserRole.client, fullName: 'Mahmoud');

/// Answers the way the server does, so the screens advance through their own
/// steps instead of stopping on a failure.
class _Server implements AuthRepository {
  static const expectedCode = '123456';

  @override
  Future<void> forgotPassword({required String email}) async {}

  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {
    if (code != expectedCode) {
      throw const AppException('That code is wrong or has expired.',
          code: 'invalid_code');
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
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      throw UnimplementedError('no profile save in this test');
}

AuthCubit _controller() {
  final server = _Server();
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

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: screen,
      ),
    );
    await decodeImages(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> shot(WidgetTester tester, String name) => expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('flows/$name.png'),
      );

  testWidgets('registration flow', (tester) async {
    await pump(
      tester,
      RegisterScreen(onContinue: (_, __, ___) {}, onGoToSignIn: () {}),
    );
    await tester.enterText(find.byType(TextField).at(0), 'Mahmoud Mohamed');
    await tester.enterText(find.byType(TextField).at(1), 'mahmoud@fitclub.app');
    await tester.enterText(find.byType(TextField).at(2), 'secret1');
    await tester.enterText(find.byType(TextField).at(3), 'secret1');
    await tester.pumpAndSettle();
    await shot(tester, 'reg-1-account');

    await pump(tester, VerifyEmailScreen(controller: _controller()));
    await tester.enterText(find.byType(TextField).at(0), '123456');
    await tester.pumpAndSettle();
    await shot(tester, 'reg-2-code');

    await pump(tester, const RegistrationSuccessScreen());
    await shot(tester, 'reg-3-done');
  });

  testWidgets('forgot password flow', (tester) async {
    await pump(
      tester,
      ResetPasswordScreen(
        controller: _controller(),
        handoff: const Duration(milliseconds: 10),
      ),
    );
    await tester.enterText(find.byType(TextField).at(0), 'mahmoud@fitclub.app');
    await tester.pumpAndSettle();
    await shot(tester, 'reset-1-email');

    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '123456');
    await tester.pumpAndSettle();
    await shot(tester, 'reset-2-code');

    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'secret1');
    await tester.enterText(find.byType(TextField).at(1), 'secret1');
    await tester.pumpAndSettle();
    await shot(tester, 'reset-3-password');

    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    await shot(tester, 'reset-4-changed');
    // Let the confirmation hand-off fire so no timer outlives the test.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
  });
}
