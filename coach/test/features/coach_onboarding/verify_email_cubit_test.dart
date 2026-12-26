import 'package:fit_club_coach/features/coach_onboarding/presentation/verify_email_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// Digits as the field would normalise them: spaces and dashes go.
String _normalize(String text) => text.replaceAll(RegExp(r'[\s-]'), '');

void main() {
  test('opens idle with no line under the field', () async {
    final cubit = VerifyEmailCubit(verify: (_) async => true);
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.problem, isNull);
    expect(cubit.state.clipboardCode, isNull);
    await cubit.close();
  });

  test('digits short of six are refused without asking the server', () async {
    var asked = false;
    final cubit = VerifyEmailCubit(verify: (_) async {
      asked = true;
      return true;
    });
    final result = await cubit.submit(
      '123',
      normalize: _normalize,
      notSixDigitsMessage: 'six digits',
      rejectedMessage: 'no',
    );
    expect(result, VerifyEmailResult.notSixDigits);
    expect(asked, isFalse);
    expect(cubit.state.problem, 'six digits');
    await cubit.close();
  });

  test('the code is normalised before it is sent', () async {
    String? sent;
    final cubit = VerifyEmailCubit(verify: (code) async {
      sent = code;
      return true;
    });
    final result = await cubit.submit(
      '123 456',
      normalize: _normalize,
      notSixDigitsMessage: 'six digits',
      rejectedMessage: 'no',
    );
    expect(result, VerifyEmailResult.accepted);
    expect(sent, '123456');
    expect(cubit.state.busy, isFalse);
    expect(cubit.state.problem, isNull);
    await cubit.close();
  });

  test('a code the server refused says so and stops waiting', () async {
    final cubit = VerifyEmailCubit(verify: (_) async => false);
    final result = await cubit.submit(
      '123456',
      normalize: _normalize,
      notSixDigitsMessage: 'six digits',
      rejectedMessage: 'that code is not right',
    );
    expect(result, VerifyEmailResult.rejected);
    expect(cubit.state.problem, 'that code is not right');
    expect(cubit.state.busy, isFalse);
    await cubit.close();
  });

  test('copied digits are offered once, and only when there are six', () async {
    final cubit = VerifyEmailCubit(verify: (_) async => true);
    cubit.offerClipboardCode('12 34', normalize: _normalize);
    expect(cubit.state.clipboardCode, isNull);
    cubit.offerClipboardCode('123 456', normalize: _normalize);
    expect(cubit.state.clipboardCode, '123456');
    await cubit.close();
  });
}
