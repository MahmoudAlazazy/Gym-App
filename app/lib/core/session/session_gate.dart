import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/coach_onboarding/domain/entities/coach_application.dart';
import '../../features/coach_onboarding/domain/usecases/load_my_coach_application.dart';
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

  /// Signed in as a client with a plan: the home screen.
  clientHome,

  /// A client who applied to coach and is waiting for the admin.
  coachPending,

  /// An approved coach: his client list is his home.
  coachClients,

  /// A coach application exists but was never submitted, so the form is where
  /// he left it rather than a fresh one.
  coachApplicationForm,

  /// The database is missing a file that has not been run. The screen names it
  /// instead of showing an empty state that looks like "no data".
  missingSchema,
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

/// Reads the session, the coach application and the questionnaire once, and
/// answers with one destination. No widget here: this is the part that a test
/// can pin down without a screen.
class SessionGate {
  const SessionGate({
    this.loadCurrentUser,
    this.loadMyCoachApplication,
    this.loadGoalProfile,
  });


  final LoadCurrentUser? loadCurrentUser;
  final LoadMyCoachApplication? loadMyCoachApplication;
  final LoadGoalProfile? loadGoalProfile;

  /// File 16 creates coach_applications; without it the coach side has nothing
  /// to read and the app must say so.
  static const String coachApplicationsFile = '16-coach-applications.sql';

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
      user = await readUser();
    } catch (e) {
      return SessionDecision.missing('supabase/schema.sql', detail: '$e');
    }
    if (user == null) {
      return const SessionDecision(SessionDestination.onboarding);
    }

    // The role is the database's, never the sign-up call's.
    if (user.role == UserRole.coach) {
      return const SessionDecision(SessionDestination.coachClients);
    }

    CoachApplication? application;
    final readApplication = loadMyCoachApplication;
    if (readApplication != null) {
      try {
        application = await readApplication();
      } on PostgrestException catch (e) {
        if (_isMissingTable(e)) {
          return SessionDecision.missing(coachApplicationsFile, detail: e.message);
        }
        return SessionDecision.missing('supabase/$coachApplicationsFile', detail: e.message);
      }
    }

    if (application != null) {
      switch (application.status) {
        case CoachApplicationStatus.pending:
          return const SessionDecision(SessionDestination.coachPending);
        case CoachApplicationStatus.approved:
          return const SessionDecision(SessionDestination.coachClients);
        case CoachApplicationStatus.draft:
        case CoachApplicationStatus.rejected:
          // A rejected application goes back to the form, which will say why
          // once the note is shown; a draft is simply unfinished.
          return const SessionDecision(SessionDestination.coachApplicationForm);
      }
    }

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
      }
    }

    return const SessionDecision(SessionDestination.clientHome);
  }

  /// Postgres answers 42P01 for a table that is not there, and PostgREST says
  /// so in words when the relationship is missing from its cache.
  static bool _isMissingTable(PostgrestException e) =>
      e.code == '42P01' ||
      e.code == 'PGRST200' ||
      e.message.contains('does not exist') ||
      e.message.contains('schema cache');
}
