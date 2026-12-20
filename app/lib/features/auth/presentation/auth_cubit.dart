import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/app_user.dart';
import '../domain/usecases/auth_usecases.dart';
import '../../../core/error/app_failure.dart';

/// Session state for the whole app: who is signed in, and the actions that
/// change it. It calls use cases and nothing else.
class AuthState {
  const AuthState({
    this.user,
    this.needsConfirmation = false,
    this.pendingEmail,
    this.busy = false,
    this.failure,
    this.isDemo = false,
    this.canSignUp = false,
  });

  final AppUser? user;

  /// True after a sign-up that produced no session: the app has to tell the
  /// person to confirm the address instead of opening the home screen.
  final bool needsConfirmation;

  /// The address a signup or a reset is waiting on, so the code screen knows
  /// what to send.
  final String? pendingEmail;

  final bool busy;

  /// The last failure, cleared by the next action.
  final AppFailure? failure;

  /// With no use cases there is no backend; the app runs on fixtures.
  final bool isDemo;

  /// True when this build has somewhere to send a new account. A screen asks
  /// this rather than assume: with no use case the answer is false and means
  /// "not configured", which is not the same as "the server said no".
  final bool canSignUp;
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    LoadCurrentUser? loadCurrentUser,
    SignIn? signIn,
    SignUp? signUp,
    SignOut? signOut,
    VerifyEmail? verifyEmail,
    ResendVerification? resendVerification,
    ForgotPassword? forgotPassword,
    VerifyResetCode? verifyResetCode,
    ResetPassword? resetPassword,
  })  : _loadCurrentUser = loadCurrentUser,
        _signIn = signIn,
        _signUp = signUp,
        _signOut = signOut,
        _verifyEmail = verifyEmail,
        _resendVerification = resendVerification,
        _forgotPassword = forgotPassword,
        _verifyResetCode = verifyResetCode,
        _resetPassword = resetPassword,
        super(AuthState(
          isDemo: loadCurrentUser == null,
          canSignUp: signUp != null,
        ));

  final LoadCurrentUser? _loadCurrentUser;
  final SignIn? _signIn;
  final SignUp? _signUp;
  final SignOut? _signOut;
  final VerifyEmail? _verifyEmail;
  final ResendVerification? _resendVerification;
  final ForgotPassword? _forgotPassword;
  final VerifyResetCode? _verifyResetCode;
  final ResetPassword? _resetPassword;

  AppUser? _user;
  bool _needsConfirmation = false;
  String? _pendingEmail;
  bool _busy = false;
  AppFailure? _failure;

  /// The address a signup or a reset is waiting on, for the screen that shows it.
  String? get pendingEmail => _pendingEmail;

  /// The account this cubit holds, for a caller that asks right after an action.
  AppUser? get user => _user;

  void _emit() {
    emit(AuthState(
      user: _user,
      needsConfirmation: _needsConfirmation,
      pendingEmail: _pendingEmail,
      busy: _busy,
      failure: _failure,
      isDemo: _loadCurrentUser == null,
      canSignUp: _signUp != null,
    ));
  }

  /// Runs one action with busy set, recording whatever failure it answers with.
  /// The screen decides how to show it.
  Future<bool> _run(Future<AppFailure?> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _failure = null;
    _emit();
    AppFailure? failure;
    try {
      failure = await action();
    } catch (error) {
      failure = AppFailure.from(error);
    }
    _busy = false;
    _failure = failure;
    _emit();
    return failure == null;
  }

  Future<bool> restore() async {
    final useCase = _loadCurrentUser;
    if (useCase == null) return false;
    return _run(() async {
      final result = await useCase();
      return result.fold(
        (failure) => failure,
        (user) {
          _user = user;
          return null;
        },
      );
    });
  }

  Future<bool> signIn({required String email, required String password}) async {
    final useCase = _signIn;
    if (useCase == null) return false;
    _needsConfirmation = false;
    final ok = await _run(() async {
      final result = await useCase(email: email, password: password);
      return result.fold(
        (failure) => failure,
        (user) {
          _user = user;
          return null;
        },
      );
    });
    return ok && _user != null;
  }

  Future<bool> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async {
    final useCase = _signUp;
    if (useCase == null) return false;
    return _run(() async {
      final result = await useCase(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
      );
      return result.fold(
        (failure) => failure,
        (outcome) {
          _user = outcome.user;
          _needsConfirmation = outcome.needsConfirmation;
          _pendingEmail = outcome.needsConfirmation ? email.trim() : null;
          return null;
        },
      );
    });
  }

  /// Confirms the address with the emailed code. On success the session exists
  /// and the app can open the home screen.
  Future<bool> verifyEmail(String code) async {
    final useCase = _verifyEmail;
    final email = _pendingEmail;
    if (useCase == null || email == null) return false;
    final ok = await _run(() async {
      final result = await useCase(email: email, code: code);
      return result.fold(
        (failure) => failure,
        (user) {
          _user = user;
          _needsConfirmation = false;
          _pendingEmail = null;
          return null;
        },
      );
    });
    return ok && _user != null;
  }

  Future<bool> resendVerification() async {
    final useCase = _resendVerification;
    final email = _pendingEmail;
    if (useCase == null || email == null) return false;
    return _run(() async {
      final result = await useCase(email: email);
      return result.fold((failure) => failure, (_) => null);
    });
  }

  /// Asks for a reset code. The address is remembered so the next step knows
  /// who it is resetting.
  Future<bool> requestPasswordReset(String email) async {
    final useCase = _forgotPassword;
    if (useCase == null) return false;
    final trimmed = email.trim();
    return _run(() async {
      final result = await useCase(email: trimmed);
      return result.fold(
        (failure) => failure,
        (_) {
          _pendingEmail = trimmed;
          return null;
        },
      );
    });
  }

  /// Checks the emailed code on its own, so the screen can move on to the new
  /// password only once the code is known to be right.
  Future<bool> verifyResetCode(String code) async {
    final useCase = _verifyResetCode;
    final email = _pendingEmail;
    if (useCase == null || email == null) return false;
    return _run(() async {
      final result = await useCase(email: email, code: code);
      return result.fold((failure) => failure, (_) => null);
    });
  }

  /// Sets the new password and then signs in with it, so a successful reset ends
  /// in a session instead of back at the login screen wondering what happened.
  Future<bool> resetPassword(String code, String newPassword) async {
    final reset = _resetPassword;
    final signInUseCase = _signIn;
    final email = _pendingEmail;
    if (reset == null || signInUseCase == null || email == null) return false;
    final ok = await _run(() async {
      final result =
          await reset(email: email, code: code, newPassword: newPassword);
      final failure = result.fold((failure) => failure, (_) => null);
      if (failure != null) return failure;
      final signedIn = await signInUseCase(email: email, password: newPassword);
      return signedIn.fold(
        (failure) => failure,
        (user) {
          _user = user;
          _needsConfirmation = false;
          _pendingEmail = null;
          return null;
        },
      );
    });
    return ok && _user != null;
  }

  Future<void> signOut() async {
    final useCase = _signOut;
    if (useCase == null) return;
    await _run(() async {
      final result = await useCase();
      return result.fold(
        (failure) => failure,
        (_) {
          _user = null;
          _needsConfirmation = false;
          return null;
        },
      );
    });
  }
}
