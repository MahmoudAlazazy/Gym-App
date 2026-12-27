import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/app_exception.dart';
import '../data/coach_repository.dart';
import 'reset_password_cubit.dart';
import '../domain/coach_application_state.dart';
import '../domain/coach_profile.dart';
import '../../../core/observability/app_log.dart';

enum SessionStage { loading, signedOut, ready, notCoach, notApproved, unreachable }

enum SignInFailure { invalidCredentials, notCoach, network }

/// Who is signed in, and whether this app may open for him.
class SessionState {
  const SessionState({
    this.stage = SessionStage.loading,
    this.profile,
    this.failure,
    this.busy = false,
    this.resetEmail,
  });

  final SessionStage stage;
  final CoachProfile? profile;
  final SignInFailure? failure;
  final bool busy;

  /// The address a reset is waiting on, so the code screen knows what to send.
  final String? resetEmail;
}

/// The coach app's session, and every action that changes it. The repository is
/// the only thing it talks to.
///
/// The coach app is coach-only: an account that signs in but is not a coach is
/// told so plainly instead of being shown a coach's screens with nothing in
/// them.
class SessionCubit extends Cubit<SessionState> implements ResetPasswordSource {
  SessionCubit(this._repo, {Stream<void>? expired}) : super(const SessionState()) {
    // A refresh that could not happen has already cleared the tokens: the coach
    // is signed out now, not at the next launch.
    _expiry = expired?.listen((_) => _signOutAfterExpiry());
  }

  final CoachRepository _repo;
  StreamSubscription<void>? _expiry;

  void _signOutAfterExpiry() {
    if (isClosed || state.stage == SessionStage.signedOut) return;
    emit(const SessionState(stage: SessionStage.signedOut));
  }

  SessionStage get stage => state.stage;
  CoachProfile? get profile => state.profile;
  SignInFailure? get failure => state.failure;
  bool get busy => state.busy;
  CoachApplicationState? get application => state.profile?.application;

  Future<void> restore() async {
    emit(const SessionState(stage: SessionStage.loading));
    try {
      final profile = await _repo.loadSignedIn();
      _apply(profile);
    } on AppException catch (error) {
      // A server that did not answer is not a coach who signed out. His token
      // is still good, and showing him the sign-in form would read as "your
      // session ended" when nothing ended. Only a refused token signs him out.
      if (error.isNetwork || error.code == 'timeout') {
        emit(SessionState(stage: SessionStage.unreachable, profile: state.profile));
      } else {
        emit(const SessionState(stage: SessionStage.signedOut));
      }
    } catch (error, stack) {
      AppLog.warn('session_cubit', error, stack);
      // Something else went wrong on the way: the same rule, the session is
      // kept and the screen offers the retry.
      emit(SessionState(stage: SessionStage.unreachable, profile: state.profile));
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    emit(SessionState(
        stage: state.stage, profile: state.profile, busy: true));
    try {
      final profile = await _repo.signIn(email: email, password: password);
      _apply(profile, busy: false);
      return state.stage == SessionStage.ready;
    } catch (error) {
      emit(SessionState(
        stage: SessionStage.signedOut,
        failure: _classify(error),
      ));
      return false;
    }
  }

  /// Emails a recovery code. False means the mail never left, so the screen can
  /// say so instead of leaving him waiting for a code that is not coming.
  Future<bool> requestPasswordReset(String email) async {
    emit(SessionState(
        stage: state.stage, profile: state.profile, busy: true));
    try {
      await _repo.forgotPassword(email.trim());
      emit(SessionState(
        stage: state.stage,
        profile: state.profile,
        resetEmail: email.trim(),
      ));
      return true;
    } catch (error, stack) {
      AppLog.warn('session_cubit', error, stack);
      emit(SessionState(stage: state.stage, profile: state.profile));
      return false;
    }
  }

  /// Checks the emailed code on its own, so the screen asks for a new password
  /// only once the code is known to be right.
  /// Null when the code is accepted, the failure when it is not.
  ///
  /// The reason used to be thrown away here, so a coach on a dead connection was
  /// told his code was wrong. The screen says what actually happened.
  Future<AppException?> verifyResetCode(String code) async {
    final email = state.resetEmail;
    if (email == null) return const AppException('No address', code: 'incomplete');
    emit(SessionState(
        stage: state.stage, profile: state.profile, busy: true));
    try {
      await _repo.verifyResetCode(email: email, code: code);
      emit(SessionState(
          stage: state.stage, profile: state.profile, resetEmail: email));
      return null;
    } catch (error) {
      emit(SessionState(
          stage: state.stage, profile: state.profile, resetEmail: email));
      return _asAppException(error);
    }
  }

  static AppException _asAppException(Object error) => error is AppException
      ? error
      : const AppException('Unexpected failure', code: 'unexpected');

  /// Sets the new password. No session is opened: he signs in himself with the
  /// password he just chose, on the form the screen returns him to.
  /// Null when the password was set, the failure when it was not.
  Future<AppException?> resetPassword(
      {required String code, required String newPassword}) async {
    final email = state.resetEmail;
    if (email == null) return const AppException('No address', code: 'incomplete');
    emit(SessionState(
        stage: state.stage, profile: state.profile, busy: true));
    try {
      await _repo.resetPassword(
          email: email, code: code, newPassword: newPassword);
      emit(SessionState(
          stage: state.stage, profile: state.profile, resetEmail: email));
      return null;
    } catch (error) {
      emit(SessionState(
          stage: state.stage, profile: state.profile, resetEmail: email));
      return _asAppException(error);
    }
  }

  @override
  Future<void> close() async {
    await _expiry?.cancel();
    return super.close();
  }

  Future<void> signOut() async {
    try {
      await _repo.signOut();
    } catch (error, stack) {
      AppLog.warn('session_cubit', error, stack);
      // The repository clears the stored pair before it tries to revoke it, so
      // a revoke that fails leaves nothing behind. Swallowing it here means a
      // coach with a bad connection still leaves the app when he asks to.
    }
    emit(const SessionState(stage: SessionStage.signedOut));
  }

  Future<bool> saveProfile({
    String? fullName,
    String? phone,
    String? headline,
    String? bio,
    String? specialty,
    String? city,
    int? yearsExperience,
  }) async {
    try {
      final profile = await _repo.saveProfile(
        fullName: fullName,
        phone: phone,
        headline: headline,
        bio: bio,
        specialty: specialty,
        city: city,
        yearsExperience: yearsExperience,
      );
      emit(SessionState(
        stage: state.stage,
        profile: profile,
        resetEmail: state.resetEmail,
      ));
      return true;
    } catch (error, stack) {
      AppLog.warn('session_cubit', error, stack);
      return false;
    }
  }

  /// What the gate should do with this account.
  ///
  /// The role is the authority: only a coach row opens the app. When the account
  /// is not one, his application row says why - waiting, never submitted, or
  /// turned down - and that is shown instead of a dashboard with nothing in it.
  void _apply(CoachProfile? profile, {bool busy = false}) {
    if (profile == null) {
      emit(SessionState(stage: SessionStage.signedOut, busy: busy));
      return;
    }
    final application = profile.application;
    // The database gates coach work on coach_applications.status = 'approved'
    // (public.is_approved_coach()), not on the role alone. An account that is a
    // coach but whose application is not approved would open a dashboard where
    // every save is refused, so it is shown the waiting screen instead. A coach
    // account with no application row at all is one that predates the
    // application flow, and it keeps working.
    final approved = application == null ||
        application.status == CoachApplicationStatus.approved;
    final stage = profile.isCoach && approved
        ? SessionStage.ready
        : (application == null ? SessionStage.notCoach : SessionStage.notApproved);
    emit(SessionState(
      stage: stage,
      profile: profile,
      resetEmail: state.resetEmail,
      busy: busy,
    ));
  }

  /// Re-reads the account. This is what the "check again" button calls, so a
  /// coach who has just been approved gets in without reinstalling the app.
  Future<void> refresh() => restore();

  /// What a failed sign-in was.
  ///
  /// The API's own code decides, not the wording of its message: a message is
  /// copy, it changes, and a network failure that happens to say "password"
  /// would otherwise read as a wrong password.
  SignInFailure _classify(Object error) {
    if (error is AppException) {
      if (error.code == 'role_forbidden' || error.code == 'coach_not_approved') {
        return SignInFailure.notCoach;
      }
      if (error.isNetwork || error.code == 'timeout') return SignInFailure.network;
      return SignInFailure.invalidCredentials;
    }
    return SignInFailure.network;
  }
}
