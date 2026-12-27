import 'dart:async';

import '../error/app_exception.dart';
import 'session_holder.dart';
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

  /// The server did not answer at all. Nothing is known about the account, so
  /// the screen says that and offers the retry: it must never be reported as a
  /// missing database file, and never as a signed-out session.
  unreachable,

  /// The answer came back, and it was not something the app understands: a
  /// broken body, a shape the schema does not have, an exception in the read.
  /// This is not a missing database file, and saying so sent people looking in
  /// the wrong place, so it has its own destination and its own screen.
  unexpected,
}

/// The decision, with the reason when it is a missing file.
class SessionDecision {
  const SessionDecision(this.destination, {this.detail});

  const SessionDecision.unexpected({this.detail})
      : destination = SessionDestination.unexpected;

  final SessionDestination destination;
  final String? detail;
}

/// Reads the session and the questionnaire once, and
/// answers with one destination. No widget here: this is the part that a test
/// can pin down without a screen.
class SessionGate {
  const SessionGate({
    this.loadCurrentUser,
    this.loadGoalProfile,
    this.bootBudget = const Duration(seconds: 45),
  });

  final LoadCurrentUser? loadCurrentUser;
  final LoadGoalProfile? loadGoalProfile;

  /// How long the splash may spend asking the server who this is.
  ///
  /// The read itself retries three times, so an unreachable or sleeping server
  /// used to hold the first screen for up to three minutes before it said
  /// anything. A budget is still right: the first screen must not be a blank
  /// brand frame for ever.
  ///
  /// The number is the deployed API's own cold start, measured twice from
  /// outside: 12.8 s when this was written, 12.34 s on 27 Dec 2026 - and that
  /// was `/api/health`, the lightest endpoint there is. `/auth/me` has to wake
  /// the same instance and then read the account, so it is slower, and a phone
  /// on 4G adds the radio's own time on top. A twelve-second budget therefore
  /// lost the race it was supposed to win: the gate gave up while the server
  /// was still waking, the person saw "the server is taking a while", and the
  /// retry then worked because the instance was awake by then. Forty-five
  /// seconds is more than three times the measured wake, still under the
  /// client's own sixty-second request timeout, and it is the one budget the
  /// whole boot path uses.
  final Duration bootBudget;

  Future<SessionDecision> decide() async {
    final readUser = loadCurrentUser;
    if (readUser == null) {
      // No backend configured: the walkthrough is the honest place to start.
      return const SessionDecision(SessionDestination.onboarding);
    }

    final AppUser? user;
    try {
      final result = await readUser().timeout(bootBudget);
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
      // The server answered, and what it said was that the token this app kept
      // is dead and could not be renewed. That is a signed-out device, not a
      // broken answer: the sign-in form is where it goes. Calling it
      // "something went wrong on our side" left the person on a retry screen
      // that retried a session which was never coming back.
      if (e.isSessionExpired) {
        return const SessionDecision(SessionDestination.onboarding);
      }
      // Anything else is an answer the app cannot use. It is not a missing
      // database file: the app has no way to know that, and naming a SQL file
      // here sent the person to the wrong problem.
      return SessionDecision.unexpected(detail: '$e');
    } on TimeoutException {
      return const SessionDecision(SessionDestination.unreachable);
    } catch (e) {
      return SessionDecision.unexpected(detail: '$e');
    }
    if (user == null) {
      // A session exists but the account behind it could not be read: the
      // server answered with nothing usable, and that is not the same as
      // nobody being signed in. Sending him to the walkthrough made a person
      // who had just signed in believe the login had failed and dropped him
      // back into the register steps; the unreachable screen says what
      // happened and offers the retry.
      if (SessionHolder.instance.isSignedIn) {
        return const SessionDecision(SessionDestination.unreachable);
      }
      return const SessionDecision(SessionDestination.onboarding);
    }

    // A coach account signs in here as a client: coaching happens in the coach
    // app, and this one has no coach surface left. The role still comes from the
    // database, never from the sign-up call.
    final readGoal = loadGoalProfile;
    if (readGoal != null) {
      try {
        final goal = await readGoal().timeout(bootBudget);
        if (goal == null) {
          return const SessionDecision(SessionDestination.clientQuestionnaire);
        }
      } on AppException {
        // The account is known and signed in; the answers are not readable.
        // Asking someone who has already answered to answer again is the wrong
        // answer, and a read that failed is not a missing questionnaire: he
        // goes into the app, where the questionnaire is one screen away. Before
        // this, the failure escaped decide() and the sign-in left him on the
        // form he had just filled in.
        return const SessionDecision(SessionDestination.clientStart);
      } on TimeoutException {
        // Same reasoning, and the same budget as the read above: this is the
        // second request the first screen waits on, and without a budget of its
        // own it could hold the splash for the client's three attempts at sixty
        // seconds each. A questionnaire that could not be read is one screen
        // away inside the app, not a reason to keep him on a brand frame.
        return const SessionDecision(SessionDestination.clientStart);
      }
    }

    return const SessionDecision(SessionDestination.clientStart);
  }
}
