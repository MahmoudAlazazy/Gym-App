import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';
import 'app_exception.dart';

/// One place that turns a failure into a sentence the coach can act on.
///
/// The API answers in English with a code (`email_already_registered`,
/// `file_too_large`, ...) and the app used to print that answer, or the
/// exception around it, into a snackbar. A coach reading "AppException:
/// email_already_registered" learns nothing he can do. The code is what says
/// what happened; the sentence is written here, once, and the technical text
/// stays where it belongs - in the log, not on his screen.
String coachErrorText(AppLocalizations l, Object? error) {
  final code = switch (error) {
    AppException e => e.code,
    _ => null,
  };
  return switch (code) {
    // The connection, before the server said anything.
    'network' || 'connection' || 'socket' => l.errNetwork,
    'timeout' => l.errTimeout,

    // The account.
    'email_already_registered' => l.errEmailTaken,
    'email_not_verified' => l.errEmailNotVerified,
    'account_suspended' || 'suspended' => l.errSuspended,
    'account_locked' || 'locked' => l.errLocked,
    'session_expired' || 'invalid_refresh_token' || 'refresh_token_reused' => l.errSession,
    'unauthorized' || 'invalid_credentials' => l.signInFailed,
    'role_forbidden' || 'coach_not_approved' || 'forbidden' => l.errNotAllowed,
    'not_found' => l.errNotFound,
    'too_many_requests' || 'rate_limited' => l.errTooMany,

    // The file he picked.
    'file_too_large' || 'too_large' => l.errFileTooLarge,
    'unsupported_media' || 'unsupported_file_type' => l.errPickDocument,
    'upload_failed' => l.errUpload,

    // The server, or something this build did not plan for.
    _ => error is AppException && (error.code?.startsWith('http_5') ?? false)
        ? l.errServer
        : l.errGeneric,
  };
}

/// The same sentence, for a widget that has a context and nothing else.
String coachErrorFor(BuildContext context, Object? error) =>
    coachErrorText(AppLocalizations.of(context), error);
