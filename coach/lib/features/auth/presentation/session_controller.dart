import 'package:flutter/foundation.dart';

import '../../../core/error/app_exception.dart';
import '../data/coach_repository.dart';
import '../domain/coach_application_state.dart';
import '../domain/coach_profile.dart';

enum SessionStage { loading, signedOut, ready, notCoach, notApproved, unreachable }

enum SignInFailure { invalidCredentials, notCoach, network }

/// Who is signed in, and whether this app may open for him.
///
/// The coach app is coach-only: an account that signs in but is not a coach is
/// told so plainly instead of being shown a coach's screens with nothing in
/// them.
class SessionController extends ChangeNotifier {
  SessionController(this._repo);

  final CoachRepository _repo;

  SessionStage _stage = SessionStage.loading;
  CoachProfile? _profile;
  SignInFailure? _failure;
  bool _busy = false;

  SessionStage get stage => _stage;
  CoachProfile? get profile => _profile;
  SignInFailure? get failure => _failure;
  bool get busy => _busy;

  Future<void> restore() async {
    _stage = SessionStage.loading;
    notifyListeners();
    try {
      final profile = await _repo.loadSignedIn();
      _apply(profile);
    } on AppException catch (error) {
      // A server that did not answer is not a coach who signed out. His token
      // is still good, and showing him the sign-in form would read as "your
      // session ended" when nothing ended. Only a refused token signs him out.
      if (error.isNetwork || error.code == 'timeout') {
        _stage = SessionStage.unreachable;
      } else {
        _stage = SessionStage.signedOut;
        _profile = null;
      }
    } catch (_) {
      // Something else went wrong on the way: the same rule, the session is
      // kept and the screen offers the retry.
      _stage = SessionStage.unreachable;
    }
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) async {
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      final profile = await _repo.signIn(email: email, password: password);
      _apply(profile);
      return _stage == SessionStage.ready;
    } catch (error) {
      _failure = _classify(error);
      _stage = SessionStage.signedOut;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  String? _resetEmail;

  /// Emails a recovery code. False means the mail never left, so the screen can
  /// say so instead of leaving him waiting for a code that is not coming.
  Future<bool> requestPasswordReset(String email) async {
    _busy = true;
    notifyListeners();
    try {
      await _repo.forgotPassword(email.trim());
      _resetEmail = email.trim();
      return true;
    } catch (_) {
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Sets the new password and opens the session, so a reset ends signed in.
  Future<bool> resetPassword({required String code, required String newPassword}) async {
    final email = _resetEmail;
    if (email == null) return false;
    _busy = true;
    notifyListeners();
    try {
      await _repo.resetPassword(email: email, code: code, newPassword: newPassword);
      final profile = await _repo.loadSignedIn();
      _apply(profile);
      return _stage == SessionStage.ready;
    } catch (_) {
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    _profile = null;
    _stage = SessionStage.signedOut;
    notifyListeners();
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
      _profile = await _repo.saveProfile(
        fullName: fullName,
        phone: phone,
        headline: headline,
        bio: bio,
        specialty: specialty,
        city: city,
        yearsExperience: yearsExperience,
      );
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// What the gate should do with this account.
  ///
  /// The role is the authority: only a coach row opens the app. When the account
  /// is not one, his application row says why - waiting, never submitted, or
  /// turned down - and that is shown instead of a dashboard with nothing in it.
  void _apply(CoachProfile? profile) {
    _profile = profile;
    if (profile == null) {
      _stage = SessionStage.signedOut;
      return;
    }
    final application = profile.application;
    // The database gates coach work on coach_applications.status = 'approved'
    // (public.is_approved_coach()), not on the role alone. An account that is a
    // coach but whose application is not approved would open a dashboard where
    // every save is refused, so it is shown the waiting screen instead. A coach
    // account with no application row at all is one that predates the
    // application flow, and it keeps working.
    final approved =
        application == null || application.status == CoachApplicationStatus.approved;
    if (profile.isCoach && approved) {
      _stage = SessionStage.ready;
      return;
    }
    _stage = application == null ? SessionStage.notCoach : SessionStage.notApproved;
  }

  /// Re-reads the account. This is what the "check again" button calls, so a
  /// coach who has just been approved gets in without reinstalling the app.
  Future<void> refresh() => restore();

  CoachApplicationState? get application => _profile?.application;

  SignInFailure _classify(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('invalid') || text.contains('credential') || text.contains('password')) {
      return SignInFailure.invalidCredentials;
    }
    if (text.contains('profile row')) return SignInFailure.invalidCredentials;
    return SignInFailure.network;
  }
}
