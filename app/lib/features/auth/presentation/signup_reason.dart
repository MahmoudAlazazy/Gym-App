import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';

/// The server's own words when there are any: "already registered" and
/// "password too short" are different problems and deserve different answers.
///
/// One copy, because a sign-up can now fail at the end of the questionnaire as
/// well as at the form, and both places must say the same thing.
String signUpReason(Object? failure, AppLocalizations t) {
  if (failure is AppException) {
    final message = failure.message.toLowerCase();
    if (message.contains('already') || message.contains('exists')) {
      return t.emailAlreadyUsed;
    }
    if (message.contains('rate limit') || message.contains('too many')) {
      return t.signUpRateLimited;
    }
    if (message.contains('invalid') && message.contains('email')) {
      return t.signUpEmailRejected;
    }
    if (message.contains('password')) return t.passwordRejected;
    if (message.contains('socket') ||
        message.contains('connection') ||
        message.contains('network') ||
        message.contains('timed out')) {
      return t.signUpNoConnection;
    }
    // Anything else is the server talking to us in its own words. Better a
    // true sentence in English than a generic one that says nothing.
    return failure.message;
  }
  if (failure != null) return failure.toString();
  // No failure object and no session: the screen still has to say what to do.
  return t.signUpNoConnection;
}
