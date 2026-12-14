import 'package:flutter/foundation.dart';

import '../data/coach_repository.dart';
import '../domain/coach_profile.dart';

enum SessionStage { loading, signedOut, ready, notCoach }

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
    } catch (_) {
      // A stored token that no longer works is the same as being signed out.
      _stage = SessionStage.signedOut;
      _profile = null;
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

  void _apply(CoachProfile? profile) {
    _profile = profile;
    if (profile == null) {
      _stage = SessionStage.signedOut;
    } else if (profile.isCoach) {
      _stage = SessionStage.ready;
    } else {
      _stage = SessionStage.notCoach;
    }
  }

  SignInFailure _classify(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('invalid') || text.contains('credential') || text.contains('password')) {
      return SignInFailure.invalidCredentials;
    }
    if (text.contains('profile row')) return SignInFailure.invalidCredentials;
    return SignInFailure.network;
  }
}
