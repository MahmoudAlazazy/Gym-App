import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';

/// The server's own words when there are any: "already registered" and
/// "password too short" are different problems and deserve different answers.
///
/// One copy, because a sign-up can now fail at the end of the questionnaire as
/// well as at the form, and both places must say the same thing.
String signUpReason(Object? failure, AppLocalizations t) {
  if (failure is AppException) {
    // The code, never the sentence. Matching English words inside the server's
    // message meant any rewording there changed what the user saw, and an
    // English sentence could land in an Arabic screen. The codes are the
    // contract: email_already_registered and conflict from the API, network and
    // timeout from the client itself.
    switch (failure.code) {
      case 'email_already_registered':
      case 'conflict':
        return t.emailAlreadyUsed;
      case 'too_many_attempts':
      case 'too_many_requests':
        return t.signUpRateLimited;
      case 'validation_failed':
      case 'validation_error':
      case 'incomplete':
        return t.signUpEmailRejected;
      case 'network':
      case 'timeout':
        return t.signUpNoConnection;
    }
    // A code this screen does not know yet: the server's own sentence is truer
    // than a generic one, so it is shown rather than replaced.
    return failure.message;
  }
  if (failure != null) return failure.toString();
  // No failure object and no session: the screen still has to say what to do.
  return t.signUpNoConnection;
}
