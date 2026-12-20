import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/core/error/coach_error_text.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every failure reaches the coach as a sentence, never as a code.
///
/// The API answers in English with a snake_case code. Those codes are what the
/// app branches on; they are not what he reads. These pin the mapping, and pin
/// that nothing technical comes out of it.

void main() {
  late AppLocalizations ar;
  late AppLocalizations en;

  setUpAll(() async {
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('a taken email says what to do about it', () {
    final text = coachErrorText(
        ar, const AppException('This email already has an account.', code: 'email_already_registered'));
    expect(text, ar.errEmailTaken);
  });

  test('the network and the clock are told apart', () {
    expect(coachErrorText(ar, const AppException('x', code: 'network')), ar.errNetwork);
    expect(coachErrorText(ar, const AppException('x', code: 'timeout')), ar.errTimeout);
  });

  test('an account state is named', () {
    expect(coachErrorText(ar, const AppException('x', code: 'account_suspended')), ar.errSuspended);
    expect(coachErrorText(ar, const AppException('x', code: 'email_not_verified')), ar.errEmailNotVerified);
    expect(coachErrorText(ar, const AppException('x', code: 'session_expired')), ar.errSession);
  });

  test('a server fault is a server fault', () {
    expect(coachErrorText(ar, const AppException('x', code: 'http_500')), ar.errServer);
  });

  test('an unknown failure still reads like a sentence', () {
    for (final error in <Object?>[null, StateError('boom'), const AppException('x', code: 'weird_new_code')]) {
      final text = coachErrorText(ar, error);
      expect(text, ar.errGeneric);
      expect(text, isNot(contains('Exception')));
      expect(text, isNot(contains('_')));
    }
  });

  test('nothing technical survives in English either', () {
    final text = coachErrorText(en, const AppException('boom', code: 'http_503'));
    expect(text, en.errServer);
    expect(text, isNot(contains('http')));
    expect(text, isNot(contains('503')));
  });
}
