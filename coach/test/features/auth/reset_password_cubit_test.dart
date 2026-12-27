import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/features/auth/presentation/reset_password_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// The session's half of a reset, with the answers a test decides.
class _Session implements ResetPasswordSource {
  _Session({this.sends = true, this.codeFailure, this.saveFailure});

  final bool sends;
  AppException? codeFailure;
  AppException? saveFailure;
  String? resetAddress;
  String? verified;
  String? savedCode;
  String? savedPassword;

  @override
  bool get busy => false;

  @override
  Future<bool> requestPasswordReset(String email) async {
    resetAddress = email;
    return sends;
  }

  @override
  Future<AppException?> verifyResetCode(String code) async {
    verified = code;
    return codeFailure;
  }

  @override
  Future<AppException?> resetPassword({
    required String code,
    required String newPassword,
  }) async {
    savedCode = code;
    savedPassword = newPassword;
    return saveFailure;
  }
}

const _words = ResetWords(
  enterEmail: 'enter an email',
  emailFailed: 'could not send',
  codeLabel: 'six digits',
  passwordTooShort: 'too short',
  passwordsDontMatch: 'do not match',
  problemFor: _problemFor,
);

String _problemFor(AppException failure) => 'server said ${failure.code}';

ResetPasswordCubit _cubit(_Session session) =>
    ResetPasswordCubit(session: session, busy: const Stream<bool>.empty());

void main() {
  test('opens on the address step', () async {
    final cubit = _cubit(_Session());
    expect(cubit.state.step, ResetStep.email);
    expect(cubit.state.problem, isNull);
    expect(cubit.state.showPassword, isFalse);
    await cubit.close();
  });

  test('an address that is not one is refused without a request', () async {
    final session = _Session();
    final cubit = _cubit(session);
    final outcome = await cubit.sendCode('nope', _words);
    expect(outcome, ResetOutcome.badEmail);
    expect(cubit.state.problem, 'enter an email');
    expect(session.resetAddress, isNull);
    await cubit.close();
  });

  test('a mail that did not go says so and stays on the address', () async {
    final cubit = _cubit(_Session(sends: false));
    final outcome = await cubit.sendCode('coach@fit.club', _words);
    expect(outcome, ResetOutcome.sendFailed);
    expect(cubit.state.problem, 'could not send');
    expect(cubit.state.step, ResetStep.email);
    await cubit.close();
  });

  test('a sent mail moves to the code step with the address trimmed', () async {
    final session = _Session();
    final cubit = _cubit(session);
    final outcome = await cubit.sendCode('  coach@fit.club ', _words);
    expect(outcome, ResetOutcome.sent);
    expect(session.resetAddress, 'coach@fit.club');
    expect(cubit.state.step, ResetStep.code);
    expect(cubit.state.problem, isNull);
    await cubit.close();
  });

  test('six digits short of six stay on the code step', () async {
    final session = _Session();
    final cubit = _cubit(session);
    final outcome = await cubit.checkCode('123', _words);
    expect(outcome, ResetOutcome.wrongCode);
    expect(cubit.state.problem, 'six digits');
    expect(session.verified, isNull);
    await cubit.close();
  });

  test('a code the server refused shows what it said', () async {
    final session = _Session(codeFailure: const AppException('nope', code: 'invalid'));
    final cubit = _cubit(session);
    await cubit.sendCode('coach@fit.club', _words);
    await cubit.checkCode('123456', _words);
    expect(session.verified, '123456');
    expect(cubit.state.problem, 'server said invalid');
    expect(cubit.state.step, ResetStep.code);
    await cubit.close();
  });

  test('a good code asks for the new password', () async {
    final cubit = _cubit(_Session());
    final outcome = await cubit.checkCode('123456', _words);
    expect(outcome, ResetOutcome.saved);
    expect(cubit.state.step, ResetStep.password);
    await cubit.close();
  });

  test('a short password and a mismatched confirmation are both named', () async {
    final session = _Session();
    final cubit = _cubit(session);
    final outcome = await cubit.savePassword(
      code: '123456',
      password: 'abc',
      confirm: 'abd',
      words: _words,
    );
    expect(outcome, ResetOutcome.failed);
    expect(cubit.state.passwordProblem, 'too short');
    expect(cubit.state.confirmProblem, 'do not match');
    expect(session.savedPassword, isNull);
    await cubit.close();
  });

  test('a good password is sent with the code and lands on the confirmation', () async {
    final session = _Session();
    final cubit = _cubit(session);
    final outcome = await cubit.savePassword(
      code: '123456',
      password: 'secret12',
      confirm: 'secret12',
      words: _words,
    );
    expect(outcome, ResetOutcome.saved);
    expect(session.savedCode, '123456');
    expect(session.savedPassword, 'secret12');
    expect(cubit.state.step, ResetStep.done);
    await cubit.close();
  });

  test('a server that turned the password down stays on the password step', () async {
    final session = _Session(saveFailure: const AppException('down', code: 'http_500'));
    final cubit = _cubit(session);
    await cubit.sendCode('coach@fit.club', _words);
    await cubit.checkCode('123456', _words);
    await cubit.savePassword(
      code: '123456',
      password: 'secret12',
      confirm: 'secret12',
      words: _words,
    );
    expect(cubit.state.problem, 'server said http_500');
    expect(cubit.state.step, ResetStep.password);
    await cubit.close();
  });

  test('copied digits are offered only when there are six of them', () async {
    final cubit = _cubit(_Session());
    cubit.offerClipboardCode('12 34', normalize: (text) => text.replaceAll(' ', ''));
    expect(cubit.state.clipboardCode, isNull);
    cubit.offerClipboardCode('123 456', normalize: (text) => text.replaceAll(' ', ''));
    expect(cubit.state.clipboardCode, '123456');
    await cubit.close();
  });

  test('the eye shows and hides the two password fields', () async {
    final cubit = _cubit(_Session());
    cubit.togglePassword();
    expect(cubit.state.showPassword, isTrue);
    cubit.togglePassword();
    expect(cubit.state.showPassword, isFalse);
    await cubit.close();
  });
}
