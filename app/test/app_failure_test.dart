import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/error/app_failure.dart';

/// One contract, one place that classifies. Every code the app can receive has
/// a kind, so a screen never reads a code string to decide what to show.
void main() {
  test('the API client\'s own codes are placed', () {
    expect(AppFailure.kindOf('network'), FailureKind.network);
    expect(AppFailure.kindOf('timeout'), FailureKind.timeout);
    expect(AppFailure.kindOf('session_expired'), FailureKind.sessionExpired);
    expect(AppFailure.kindOf('too_many_requests'), FailureKind.tooManyRequests);
  });

  test('the backend\'s refusal codes are placed', () {
    expect(AppFailure.kindOf('unauthorized'), FailureKind.unauthorized);
    expect(AppFailure.kindOf('role_forbidden'), FailureKind.forbidden);
    expect(AppFailure.kindOf('coach_not_approved'), FailureKind.forbidden);
    expect(AppFailure.kindOf('email_not_verified'), FailureKind.forbidden);
    expect(AppFailure.kindOf('validation_failed'), FailureKind.validation);
    expect(AppFailure.kindOf('not_found'), FailureKind.notFound);
    expect(AppFailure.kindOf('conflict'), FailureKind.conflict);
    expect(AppFailure.kindOf('internal_error'), FailureKind.server);
  });

  test('a bare status is placed too', () {
    expect(AppFailure.kindOf('http_500'), FailureKind.server);
    expect(AppFailure.kindOf('http_503'), FailureKind.server);
    expect(AppFailure.kindOf('http_401'), FailureKind.unauthorized);
    expect(AppFailure.kindOf('http_403'), FailureKind.forbidden);
    expect(AppFailure.kindOf('http_404'), FailureKind.notFound);
    expect(AppFailure.kindOf('http_409'), FailureKind.conflict);
    expect(AppFailure.kindOf('http_422'), FailureKind.validation);
    expect(AppFailure.kindOf('http_429'), FailureKind.tooManyRequests);
  });

  test('a code nobody placed is unknown, not a crash', () {
    expect(AppFailure.kindOf('something_new'), FailureKind.unknown);
    expect(AppFailure.kindOf(null), FailureKind.unknown);
    expect(AppFailure.kindOf(''), FailureKind.unknown);
    expect(AppFailure.kindOf('http_abc'), FailureKind.unknown);
  });

  test('an AppException keeps its message and code', () {
    final failure = AppFailure.from(
        const AppException('Email not verified.', code: 'email_not_verified'));
    expect(failure.code, 'email_not_verified');
    expect(failure.message, 'Email not verified.');
    expect(failure.kind, FailureKind.forbidden);
  });

  test('a failure that is not the app\'s becomes unknown', () {
    final failure = AppFailure.from(StateError('boom'));
    expect(failure.kind, FailureKind.unknown);
    expect(failure.code, isNull);
  });

  test('what can be retried, and what cannot', () {
    expect(
        AppFailure.from(const AppException('x', code: 'network')).isRetryable,
        isTrue);
    expect(
        AppFailure.from(const AppException('x', code: 'timeout')).isRetryable,
        isTrue);
    expect(
        AppFailure.from(const AppException('x', code: 'internal_error'))
            .isRetryable,
        isTrue);
    expect(
        AppFailure.from(const AppException('x', code: 'role_forbidden'))
            .isRetryable,
        isFalse);
    expect(
        AppFailure.from(const AppException('x', code: 'session_expired'))
            .isRetryable,
        isFalse);
    expect(
        AppFailure.from(const AppException('x', code: 'email_not_verified'))
            .isRetryable,
        isFalse);
  });

  test('the session and auth flags follow the kind', () {
    expect(
        AppFailure.from(const AppException('x', code: 'session_expired'))
            .isSessionExpired,
        isTrue);
    expect(
        AppFailure.from(const AppException('x', code: 'unauthorized')).isAuth,
        isTrue);
    expect(
        AppFailure.from(const AppException('x', code: 'timeout')).isNetwork,
        isTrue);
    expect(
        AppFailure.from(const AppException('x', code: 'not_found')).isAuth,
        isFalse);
  });
}
