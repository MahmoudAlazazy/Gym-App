import 'package:fpdart/fpdart.dart';

import '../../../core/error/app_exception.dart';

/// What went wrong with one auth call, as a value instead of a throw.
class AuthFailure {
  const AuthFailure(this.message, {this.code});

  final String message;

  /// The provider's own code, when it gave one, so a screen can tell a refusal
  /// from a dropped connection without reading the sentence.
  final String? code;

  bool get isNetwork => code == 'network' || code == 'timeout';

  factory AuthFailure.from(Object error) {
    if (error is AppException) {
      return AuthFailure(error.message, code: error.code);
    }
    return AuthFailure('$error');
  }

  @override
  String toString() => 'AuthFailure($code): $message';
}

/// Runs one auth call and answers with the value or the failure, never with a
/// throw: every caller is forced to look at both sides.
Future<Either<AuthFailure, T>> guardAuth<T>(Future<T> Function() call) async {
  try {
    return Right(await call());
  } catch (error) {
    return Left(AuthFailure.from(error));
  }
}
