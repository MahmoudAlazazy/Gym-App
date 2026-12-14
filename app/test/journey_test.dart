import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_controller.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The journeys, walked as a person walks them: fill the form, press the button,
/// land on the next screen - or see why not. No screenshots here; this is about
/// whether the app moves.

class _Auth implements AuthRepository {
  _Auth({this.failWith, this.needsConfirmation = false});

  final AppException? failWith;
  final bool needsConfirmation;
  int signUps = 0;

  @override
  Future<AppUser?> currentUser() async => null;

  @override
  Future<AppUser> signIn({required String email, required String password}) async =>
      const AppUser(id: 'u1', role: UserRole.client);

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async {
    signUps++;
    if (failWith != null) throw failWith!;
    return SignUpOutcome(
      user: needsConfirmation ? null : const AppUser(id: 'u1', role: UserRole.client, fullName: 'Mahmoud'),
      needsConfirmation: needsConfirmation,
    );
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<AppUser> verifyEmail({required String email, required String code}) async =>
      await currentUser() ?? (throw const AppException('nothing signed in', code: 'auth'));

  @override
  Future<void> resendVerification({required String email}) async {}

  @override
  Future<void> forgotPassword({required String email}) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {}
}

Widget _app(Widget home, {required String nextRoute, required Widget next}) {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: home,
    routes: {nextRoute: (_) => next},
  );
}

void main() {
  testWidgets('a client who signs up is carried into the questionnaire', (tester) async {
    final auth = _Auth();
    var arrived = false;

    await tester.pumpWidget(_app(
      RegisterScreen(
        controller: AuthController(signUp: SignUp(auth)),
        onSignedUp: () => arrived = true,
      ),
      nextRoute: '/questionnaire',
      next: const Scaffold(body: Text('questionnaire')),
    ));

    await tester.enterText(find.byType(TextField).at(0), 'Mahmoud Mohamed');
    await tester.enterText(find.byType(TextField).at(1), 'mahmoud@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'secret123');
    await tester.enterText(find.byType(TextField).at(3), 'secret123');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(auth.signUps, 1);
    expect(arrived, isTrue, reason: 'the journey continues, it does not stop at the form');
  });

  testWidgets('a failed sign-up says why and stays put', (tester) async {
    final auth = _Auth(failWith: const AppException('User already registered', code: 'user_exists'));
    var arrived = false;

    await tester.pumpWidget(_app(
      RegisterScreen(
        controller: AuthController(signUp: SignUp(auth)),
        onSignedUp: () => arrived = true,
      ),
      nextRoute: '/questionnaire',
      next: const Scaffold(body: Text('questionnaire')),
    ));

    await tester.enterText(find.byType(TextField).at(0), 'Mahmoud');
    await tester.enterText(find.byType(TextField).at(1), 'mahmoud@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'secret123');
    await tester.enterText(find.byType(TextField).at(3), 'secret123');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(arrived, isFalse, reason: 'nobody moves on without an account');
    expect(find.text('This email already has an account. Sign in instead.'), findsOneWidget);
  });

  testWidgets('a sign-up that needs confirmation does not pretend to be signed in', (tester) async {
    final auth = _Auth(needsConfirmation: true);
    var arrived = false;

    await tester.pumpWidget(_app(
      RegisterScreen(
        controller: AuthController(signUp: SignUp(auth)),
        onSignedUp: () => arrived = true,
      ),
      nextRoute: '/questionnaire',
      next: const Scaffold(body: Text('questionnaire')),
    ));

    await tester.enterText(find.byType(TextField).at(0), 'Mahmoud');
    await tester.enterText(find.byType(TextField).at(1), 'mahmoud@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'secret123');
    await tester.enterText(find.byType(TextField).at(3), 'secret123');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(arrived, isFalse);
    // The account does not exist yet: the next screen asks for the code the
    // server emailed, which is where a sign-up that needs confirmation ends.
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
  });

  testWidgets('mismatched passwords never reach the server', (tester) async {
    final auth = _Auth();
    await tester.pumpWidget(_app(
      RegisterScreen(controller: AuthController(signUp: SignUp(auth))),
      nextRoute: '/questionnaire',
      next: const Scaffold(body: Text('questionnaire')),
    ));

    await tester.enterText(find.byType(TextField).at(0), 'Mahmoud');
    await tester.enterText(find.byType(TextField).at(1), 'mahmoud@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'secret123');
    await tester.enterText(find.byType(TextField).at(3), 'different1');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(auth.signUps, 0);
    expect(find.text('The two passwords do not match.'), findsOneWidget);
  });
}
