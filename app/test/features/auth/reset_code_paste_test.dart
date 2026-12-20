// The six digits, as they arrive from a mail app.
//
// A code copied out of Gmail can carry a space or a dash, and the API compares
// digits only. These tests hold the field to that: a paste with spaces or dashes
// lands as six digits, the flow sends those digits, and a code already on the
// clipboard is offered instead of retyped.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/reset_code.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';
import 'package:gym_app/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

const _client = AppUser(id: 'u1', role: UserRole.client, fullName: 'Mahmoud');

/// The server as the app meets it: the reset code is compared as digits, so a
/// code that arrives with a space in it only works if the app cleans it first.
class _Server implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {}

  _Server({this.expectedCode = '540053'});

  final String expectedCode;
  final List<String> codes = <String>[];

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      throw UnimplementedError('no profile save in this test');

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
  Future<void> forgotPassword({required String email}) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    codes.add(code);
    if (code != expectedCode) {
      throw const AppException('That reset code is not correct.',
          code: 'bad_code');
    }
  }

  @override
  Future<void> signOut() async {}
}

AuthCubit _controller(_Server server) => AuthCubit(
      signIn: SignIn(server),
      signUp: SignUp(server),
      signOut: SignOut(server),
      verifyEmail: VerifyEmail(server),
      resendVerification: ResendVerification(server),
      forgotPassword: ForgotPassword(server),
      verifyResetCode: VerifyResetCode(server),
    resetPassword: ResetPassword(server),
    );

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.dark,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('a pasted code keeps its digits and drops the rest', () {
    expect(normalizeResetCode('540053'), '540053');
    expect(normalizeResetCode('540 053'), '540053');
    expect(normalizeResetCode('540-053'), '540053');
    expect(normalizeResetCode(' 540 053\n'), '540053');
    expect(normalizeResetCode('540\u00a0053'), '540053');
    expect(normalizeResetCode('5400531234'), '540053');
    expect(normalizeResetCode('no code here'), '');
  });

  testWidgets('a code pasted with spaces and dashes completes the reset',
      (tester) async {
    final server = _Server();
    await _pump(
        tester,
        ResetPasswordScreen(
            controller: _controller(server), handoff: Duration.zero));

    await tester.enterText(find.byType(TextField).first, 'mahmoud@fitclub.app');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send the code'));
    await tester.pumpAndSettle();

    // The code step: pasted with a space, then accepted on its own.
    await tester.enterText(find.byType(TextField).at(0), '540 053');
    await tester.pumpAndSettle();
    expect(server.codes, isEmpty, reason: 'nothing is sent before the button');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // The password step: both fields, then the save.
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'secret1');
    await tester.enterText(fields.at(1), 'secret1');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save the password').first);
    await tester.pumpAndSettle();

    expect(server.codes, ['540053'],
        reason: 'the spaces are gone before the server sees the code');
  });

  testWidgets('a code already on the clipboard is offered, and fills the field',
      (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return <String, dynamic>{'text': '540-053'};
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final server = _Server();
    await _pump(tester, ResetPasswordScreen(controller: _controller(server)));

    await tester.enterText(find.byType(TextField).first, 'mahmoud@fitclub.app');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send the code'));
    await tester.pumpAndSettle();

    expect(find.text('Paste the code'), findsOneWidget,
        reason: 'the clipboard code is offered on the code step');
    await tester.tap(find.text('Paste the code'));
    await tester.pumpAndSettle();

    final codeField = tester.widget<TextField>(find.byType(TextField).at(0));
    expect(codeField.controller?.text, '540053',
        reason: 'the offer fills the cleaned digits, not the dashes');
  });

  testWidgets('a short or mismatched password is refused on the field',
      (tester) async {
    final server = _Server();
    await _pump(
        tester,
        ResetPasswordScreen(
            controller: _controller(server), handoff: Duration.zero));

    await tester.enterText(find.byType(TextField).first, 'mahmoud@fitclub.app');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send the code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '540053');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Too short, and the rule is stated next to the field before it is broken.
    expect(find.text('At least 6 characters'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'abc');
    await tester.enterText(find.byType(TextField).at(1), 'abc');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save the password'));
    await tester.pumpAndSettle();
    expect(find.text('The password needs at least 6 characters.'),
        findsOneWidget);
    expect(server.codes, isEmpty, reason: 'nothing is sent while it is invalid');

    // Long enough, but the two do not match.
    await tester.enterText(find.byType(TextField).at(0), 'secret1');
    await tester.enterText(find.byType(TextField).at(1), 'secret2');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save the password'));
    await tester.pumpAndSettle();
    expect(find.text('The two passwords do not match.'), findsOneWidget);
    expect(server.codes, isEmpty);
  });
}
