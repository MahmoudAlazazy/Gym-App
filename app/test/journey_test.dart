import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The journeys, walked as a person walks them: fill the form, press the button,
/// land on the next screen - or see why not. No screenshots here; this is about
/// whether the app moves.

class _Auth implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {}

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      throw UnimplementedError('no profile save in this test');
  int signUps = 0;

  @override
  Future<AppUser?> currentUser() async => null;

  @override
  Future<AppUser> signIn(
          {required String email, required String password}) async =>
      const AppUser(id: 'u1', role: UserRole.client);

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async {
    signUps++;
    return const SignUpOutcome(
      user: AppUser(id: 'u1', role: UserRole.client, fullName: 'Mahmoud'),
      needsConfirmation: false,
    );
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<AppUser> verifyEmail(
          {required String email, required String code}) async =>
      await currentUser() ??
      (throw const AppException('nothing signed in', code: 'auth'));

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
  testWidgets('a complete form is held, not sent: nothing is created here',
      (tester) async {
    final auth = _Auth();
    String? keptName;
    String? keptEmail;
    var arrived = false;

    await tester.pumpWidget(_app(
      RegisterScreen(
        controller: AuthCubit(signUp: SignUp(auth)),
        onContinue: (fullName, email, password) {
          keptName = fullName;
          keptEmail = email;
          arrived = true;
        },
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

    expect(arrived, isTrue,
        reason: 'the journey continues to the questionnaire');
    expect(keptName, 'Mahmoud Mohamed');
    expect(keptEmail, 'mahmoud@example.com');
    // The rule he asked for: the form does not register anybody.
    expect(auth.signUps, 0, reason: 'no account is created from this screen');
  });

  testWidgets('mismatched passwords never leave the form', (tester) async {
    final auth = _Auth();
    var arrived = false;
    await tester.pumpWidget(_app(
      RegisterScreen(
        controller: AuthCubit(signUp: SignUp(auth)),
        onContinue: (_, __, ___) => arrived = true,
      ),
      nextRoute: '/questionnaire',
      next: const Scaffold(body: Text('questionnaire')),
    ));

    await tester.enterText(find.byType(TextField).at(0), 'Mahmoud');
    await tester.enterText(find.byType(TextField).at(1), 'mahmoud@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'secret123');
    await tester.enterText(find.byType(TextField).at(3), 'different1');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(arrived, isFalse);
    expect(auth.signUps, 0);
    expect(find.text('The two passwords do not match.'), findsOneWidget);
  });

  testWidgets('a short password never leaves the form', (tester) async {
    var arrived = false;
    await tester.pumpWidget(_app(
      RegisterScreen(onContinue: (_, __, ___) => arrived = true),
      nextRoute: '/questionnaire',
      next: const Scaffold(body: Text('questionnaire')),
    ));

    await tester.enterText(find.byType(TextField).at(0), 'Mahmoud');
    await tester.enterText(find.byType(TextField).at(1), 'mahmoud@example.com');
    await tester.enterText(find.byType(TextField).at(2), '123');
    await tester.enterText(find.byType(TextField).at(3), '123');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(arrived, isFalse);
    expect(
        find.text('The password needs at least 6 characters.'), findsOneWidget);
  });
}
