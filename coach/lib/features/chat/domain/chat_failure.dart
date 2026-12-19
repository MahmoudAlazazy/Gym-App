import 'package:fpdart/fpdart.dart';

import '../../../core/error/app_exception.dart';

/// What went wrong with one chat call, as a value instead of a throw.
///
/// A repository answers with this on the left and the result on the right, so a
/// caller has to deal with the failure to reach the value; nothing is swallowed
/// by a catch that forgot to look.
class ChatFailure {
  const ChatFailure(this.message, {this.code});

  final String message;

  /// The API's own code, when it gave one, so a screen can tell a refused
  /// permission from a dropped connection without reading the sentence.
  final String? code;

  bool get isNetwork => code == 'network' || code == 'timeout';

  /// Anything thrown becomes the same shape, so a caller never handles two
  /// kinds of failure in two ways.
  factory ChatFailure.from(Object error) {
    if (error is AppException) return ChatFailure(error.message, code: error.code);
    return ChatFailure('$error');
  }

  @override
  String toString() => 'ChatFailure($code): $message';
}

/// Runs one chat call and answers with the value or the failure, never with a
/// throw: every caller is forced to look at both sides.
Future<Either<ChatFailure, T>> guardChat<T>(Future<T> Function() call) async {
  try {
    return Right(await call());
  } catch (error) {
    return Left(ChatFailure.from(error));
  }
}
