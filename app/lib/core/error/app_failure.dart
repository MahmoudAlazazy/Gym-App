import 'package:fpdart/fpdart.dart';

import 'app_exception.dart';

/// What kind of failure it was, in the app's own terms.
///
/// The screens need this and nothing else: a retry button, a sign-in again
/// prompt, or a plain sentence. Everything that talks to the outside world
/// answers with one of these kinds, so no screen has to read a code string.
enum FailureKind {
  /// The phone is offline or the host is unreachable.
  network,

  /// The server took longer than the app waits.
  timeout,

  /// The token is gone and the refresh did not bring it back.
  sessionExpired,

  /// The server did not accept who is calling.
  unauthorized,

  /// The server knows who is calling and refuses: wrong role, not approved,
  /// email not verified yet.
  forbidden,

  /// What was sent was not acceptable.
  validation,

  /// There is nothing there.
  notFound,

  /// The write clashes with the current state.
  conflict,

  /// Too many attempts, or a rate limit.
  tooManyRequests,

  /// The server broke, not the request.
  server,

  /// Anything the app cannot place. The one kind a screen may show as a plain
  /// "something went wrong".
  unknown,
}

/// The single failure contract of the app.
///
/// It carries three things and no more: what kind of failure it was, the
/// provider's own code when it gave one, and a sentence that is only ever a
/// fallback. Screens branch on [kind] (and, when they must, on [code]); they do
/// not show [message] to a person.
class AppFailure {
  const AppFailure(
    this.message, {
    this.code,
    this.kind = FailureKind.unknown,
    this.status,
  });

  /// Builds the one contract out of whatever was thrown.
  factory AppFailure.from(Object error) {
    if (error is AppFailure) return error;
    if (error is AppException) {
      return AppFailure(
        error.message,
        code: error.code,
        kind: kindOf(error.code),
      );
    }
    return AppFailure(error.toString());
  }

  /// The sentence the provider sent, or the app's own fallback. Not for display.
  final String message;

  /// The provider's code, untouched, for the few screens that must tell one
  /// refusal from another (`email_not_verified`, `coach_not_approved`, ...).
  final String? code;

  final FailureKind kind;

  /// The HTTP status, when the failure came from a response.
  final int? status;

  bool get isNetwork =>
      kind == FailureKind.network || kind == FailureKind.timeout;

  bool get isSessionExpired => kind == FailureKind.sessionExpired;

  bool get isAuth =>
      kind == FailureKind.unauthorized ||
      kind == FailureKind.sessionExpired;

  /// Whether trying the same call again could work.
  bool get isRetryable => switch (kind) {
        FailureKind.network ||
        FailureKind.timeout ||
        FailureKind.tooManyRequests ||
        FailureKind.server =>
          true,
        _ => false,
      };

  /// The one place a code becomes a kind. Every code the API client and the
  /// backend can produce is placed here, so no caller has to guess.
  static FailureKind kindOf(String? code) {
    if (code == null || code.isEmpty) return FailureKind.unknown;
    switch (code) {
      case 'network':
        return FailureKind.network;
      case 'timeout':
        return FailureKind.timeout;
      case 'session_expired':
        return FailureKind.sessionExpired;
      case 'auth':
      case 'unauthorized':
        return FailureKind.unauthorized;
      case 'forbidden':
      case 'role_forbidden':
      case 'coach_not_approved':
      case 'email_not_verified':
        return FailureKind.forbidden;
      case 'validation_failed':
      case 'validation_error':
      case 'incomplete':
        return FailureKind.validation;
      case 'not_found':
        return FailureKind.notFound;
      case 'conflict':
        return FailureKind.conflict;
      case 'too_many_requests':
        return FailureKind.tooManyRequests;
      case 'internal_error':
      case 'server_error':
        return FailureKind.server;
      case 'unknown':
        return FailureKind.unknown;
    }
    if (code.startsWith('http_')) {
      final status = int.tryParse(code.substring(5));
      if (status != null) return kindOfStatus(status);
    }
    return FailureKind.unknown;
  }

  /// A bare status, for a response that carried no code.
  static FailureKind kindOfStatus(int status) => switch (status) {
        401 => FailureKind.unauthorized,
        403 => FailureKind.forbidden,
        404 => FailureKind.notFound,
        409 => FailureKind.conflict,
        422 => FailureKind.validation,
        429 => FailureKind.tooManyRequests,
        >= 500 => FailureKind.server,
        >= 400 => FailureKind.validation,
        _ => FailureKind.unknown,
      };

  @override
  String toString() => 'AppFailure($kind/${code ?? '-'}): $message';
}

/// Runs one call and answers with the value or the one failure contract, never
/// with a throw: every caller is forced to look at both sides.
Future<Either<AppFailure, T>> guardFailure<T>(Future<T> Function() call) async {
  try {
    return Right(await call());
  } catch (error) {
    return Left(AppFailure.from(error));
  }
}
