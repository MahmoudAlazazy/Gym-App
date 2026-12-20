import 'package:supabase_flutter/supabase_flutter.dart';

import '../error/app_exception.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/onboarding/domain/usecases/goal_usecases.dart';

/// Where the app opens, decided from what is actually in the database rather
/// than from the last thing the person tapped.
///
/// This is the difference between reopening the app and being told the truth -
/// "your application is with us" - and reopening it to a blank form that asks
/// him to apply again.
enum SessionDestination {
  /// Nobody is signed in, or there is no backend at all: start the walkthrough.
  onboarding,

  /// Signed in as a client who has not answered the questionnaire yet.
  clientQuestionnaire,

  /// Signed in as a client with answers on file: the coach directory. He picks
  /// a coach, sees that coach's memberships, subscribes, and only then reaches
  /// his own area.
  clientStart,

  /// The database is missing a file that has not been run. The screen names it
  /// instead of showing an empty state that looks like "no data".
  missingSchema,

  /// The server did not answer at all. Nothing is known about the account, so
  /// the screen says that and offers the retry: it must never be reported as a
  /// missing database file, and never as a signed-out session.
  unreachable,
}

/// The decision, with the reason when it is a missing file.
class SessionDecision {
  const SessionDecision(this.destination, {this.missingFile, this.detail});

  const SessionDecision.missing(this.missingFile, {this.detail})
      : destination = SessionDestination.missingSchema;

  final SessionDestination destination;
  final String? missingFile;
  final String? detail;
}

/// Reads the session and the questionnaire once, and
/// answers with one destination. No widget here: this is the part that a test
/// can pin down without a screen.
class SessionGate {
  const SessionGate({
    this.loadCurrentUser,
    this.loadGoalProfile,
  });

  final LoadCurrentUser? loadCurrentUser;
  final LoadGoalProfile? loadGoalProfile;

  /// File 18 creates the current_goal_profile view the questionnaire writes to.
  static const String goalProfileFile = '18-delta-goal-profile-and-met.sql';

  Future<SessionDecision> decide() async {
    final readUser = loadCurrentUser;
    if (readUser == null) {
      // No backend configured: the walkthrough is the honest place to start.
      return const SessionDecision(SessionDestination.onboarding);
    }

    final AppUser? user;
    try {
      final result = await readUser();
      final failure = result.fold((failure) => failure, (_) => null);
      if (failure != null) {
        throw AppException(failure.message, code: failure.code);
      }
      user = result.fold((_) => null, (user) => user);
    } on AppException catch (e) {
      // A request that timed out or never left says nothing about the schema,
      // and it says nothing about his session either.
      if (e.isNetwork || e.code == 'timeout') {
        return const SessionDecision(SessionDestination.unreachable);
      }
      return SessionDecision.missing('supabase/schema.sql', detail: '$e');
    } catch (e) {
      return SessionDecision.missing('supabase/schema.sql', detail: '$e');
    }
    if (user == null) {
      return const SessionDecision(SessionDestination.onboarding);
    }

    // A coach account signs in here as a client: coaching happens in the coach
    // app, and this one has no coach surface left. The role still comes from the
    // database, never from the sign-up call.
    final readGoal = loadGoalProfile;
    if (readGoal != null) {
      try {
        final goal = await readGoal();
        if (goal == null) {
          return const SessionDecision(SessionDestination.clientQuestionnaire);
        }
      } on PostgrestException catch (e) {
        if (_isMissingTable(e)) {
          return SessionDecision.missing(goalProfileFile, detail: e.message);
        }
      } on AppException {
        // The account is known and signed in; the answers are not readable.
        // Asking someone who has already answered to answer again is the wrong
        // answer, and a read that failed is not a missing questionnaire: he
        // goes into the app, where the questionnaire is one screen away. Before
        // this, the failure escaped decide() and the sign-in left him on the
        // form he had just filled in.
        return const SessionDecision(SessionDestination.clientStart);
      }
    }

    return const SessionDecision(SessionDestination.clientStart);
  }

  /// Postgres answers 42P01 for a table that is not there, and PostgREST says
  /// so in words when the relationship is missing from its cache.
  static bool _isMissingTable(PostgrestException e) =>
      e.code == '42P01' ||
      e.code == 'PGRST200' ||
      e.message.contains('does not exist') ||
      e.message.contains('schema cache');
}
