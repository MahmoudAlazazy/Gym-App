import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/auth_failure.dart';
import '../domain/entities/app_user.dart';
import '../domain/usecases/auth_usecases.dart';

/// One value that means "leave this field as it is", so a copy can clear a
/// nullable field without a second flag for every one of them.
const Object _keep = Object();

/// Session state for the whole app: who is signed in, and the actions that
/// change it. Every field is read-only; the cubit replaces the state instead of
/// writing into it.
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

  /// True while an action is running. A second tap while it is set is ignored,
  /// so one press can never send two requests.
  final bool busy;

  /// The last failure, cleared by the next action.
  final AuthFailure? failure;

  /// With no use cases there is no backend; the app runs on fixtures.
  final bool isDemo;

  /// True when this build has somewhere to send a new account. A screen asks
  /// this rather than assume: with no use case the answer is false and means
  /// "not configured", which is not the same as "the server said no".
  final bool canSignUp;

  /// The same state with the named fields replaced. [user], [pendingEmail] and
  /// [failure] are nullable and are cleared on purpose, so passing null clears
  /// them and leaving the argument out keeps them.
  AuthState copyWith({
    Object? user = _keep,
    bool? needsConfirmation,
    Object? pendingEmail = _keep,
    bool? busy,
    Object? failure = _keep,
    bool? isDemo,
    bool? canSignUp,
  }) =>
      AuthState(
        user: identical(user, _keep) ? this.user : user as AppUser?,
        needsConfirmation: needsConfirmation ?? this.needsConfirmation,
        pendingEmail: identical(pendingEmail, _keep)
            ? this.pendingEmail
            : pendingEmail as String?,
        busy: busy ?? this.busy,
        failure:
            identical(failure, _keep) ? this.failure : failure as AuthFailure?,
        isDemo: isDemo ?? this.isDemo,
        canSignUp: canSignUp ?? this.canSignUp,
      );

  @override
  bool operator ==(Object other) =>
      other is AuthState &&
      other.user?.id == user?.id &&
      other.needsConfirmation == needsConfirmation &&
      other.pendingEmail == pendingEmail &&
      other.busy == busy &&
      other.failure?.message == failure?.message &&
      other.failure?.code == failure?.code &&
      other.isDemo == isDemo &&
      other.canSignUp == canSignUp;

  @override
  int get hashCode => Object.hash(
        user?.id,
        needsConfirmation,
        pendingEmail,
        busy,
        failure?.message,
        failure?.code,
        isDemo,
        canSignUp,
      );
}

/// The session: who is signed in, and the actions that change it. It calls use
/// cases and nothing else, and holds no field of its own - everything it knows
/// is in the state it emits.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    LoadCurrentUser? loadCurrentUser,
    SignIn? signIn,
    SignUp? signUp,
    SignOut? signOut,
    VerifyEmail? verifyEmail,
    ResendVerification? resendVerification,
    ForgotPassword? forgotPassword,
    ResetPassword? resetPassword,
  })  : _loadCurrentUser = loadCurrentUser,
        _signIn = signIn,
        _signUp = signUp,
        _signOut = signOut,
        _verifyEmail = verifyEmail,
        _resendVerification = resendVerification,
        _forgotPassword = forgotPassword,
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
  final ResetPassword? _resetPassword;

  /// Runs one action with busy set, recording whatever failure it answers with.
  /// The screen decides how to show it. A call that arrives while another is
  /// running is ignored, and an action that finishes after the cubit closed
  /// writes nothing.
  Future<bool> _run(
      Future<AuthState> Function(AuthState current) action) async {
    if (state.busy) return false;
    emit(state.copyWith(busy: true, failure: null));
    AuthState next;
    try {
      next = await action(state);
    } catch (error) {
      next = state.copyWith(failure: AuthFailure.from(error));
    }
    final ok = next.failure == null;
    if (isClosed) return ok;
    emit(next.copyWith(busy: false));
    return ok;
  }

  /// Reads the account the device already holds. The only read that decides
  /// whether the app opens signed in.
  Future<bool> restore() async {
    final useCase = _loadCurrentUser;
    if (useCase == null) return false;
    return _run((current) async {
      final result = await useCase();
      return result.fold(
        (failure) => current.copyWith(failure: failure),
        (user) => current.copyWith(user: user),
      );
    });
  }

  Future<bool> signIn({required String email, required String password}) async {
    final useCase = _signIn;
    if (useCase == null) return false;
    final ok = await _run((current) async {
      final result = await useCase(email: email, password: password);
      return result.fold(
        (failure) =>
            current.copyWith(needsConfirmation: false, failure: failure),
        (user) => current.copyWith(needsConfirmation: false, user: user),
      );
    });
    return ok && state.user != null;
  }

  Future<bool> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async {
    final useCase = _signUp;
    if (useCase == null) return false;
    return _run((current) async {
      final result = await useCase(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
      );
      return result.fold(
        (failure) => current.copyWith(failure: failure),
        (outcome) => current.copyWith(
          user: outcome.user,
          needsConfirmation: outcome.needsConfirmation,
          pendingEmail: outcome.needsConfirmation ? email.trim() : null,
        ),
      );
    });
  }

  /// Confirms the address with the emailed code. On success the session exists
  /// and the app can open the home screen.
  Future<bool> verifyEmail(String code) async {
    final useCase = _verifyEmail;
    final email = state.pendingEmail;
    if (useCase == null || email == null) return false;
    final ok = await _run((current) async {
      final result = await useCase(email: email, code: code);
      return result.fold(
        (failure) => current.copyWith(failure: failure),
        (user) => current.copyWith(
          user: user,
          needsConfirmation: false,
          pendingEmail: null,
        ),
      );
    });
    return ok && state.user != null;
  }

  Future<bool> resendVerification() async {
    final useCase = _resendVerification;
    final email = state.pendingEmail;
    if (useCase == null || email == null) return false;
    return _run((current) async {
      final result = await useCase(email: email);
      return result.fold(
        (failure) => current.copyWith(failure: failure),
        (_) => current,
      );
    });
  }

  /// Asks for a reset code. The address is remembered so the next step knows
  /// who it is resetting.
  Future<bool> requestPasswordReset(String email) async {
    final useCase = _forgotPassword;
    if (useCase == null) return false;
    final trimmed = email.trim();
    return _run((current) async {
      final result = await useCase(email: trimmed);
      return result.fold(
        (failure) => current.copyWith(failure: failure),
        (_) => current.copyWith(pendingEmail: trimmed),
      );
    });
  }

  /// Sets the new password and then signs in with it, so a successful reset ends
  /// in a session instead of back at the login screen wondering what happened.
  Future<bool> resetPassword(String code, String newPassword) async {
    final reset = _resetPassword;
    final signInUseCase = _signIn;
    final email = state.pendingEmail;
    if (reset == null || signInUseCase == null || email == null) return false;
    final ok = await _run((current) async {
      final result =
          await reset(email: email, code: code, newPassword: newPassword);
      final failure = result.fold((failure) => failure, (_) => null);
      if (failure != null) return current.copyWith(failure: failure);
      final signedIn = await signInUseCase(email: email, password: newPassword);
      return signedIn.fold(
        (failure) => current.copyWith(failure: failure),
        (user) => current.copyWith(
          user: user,
          needsConfirmation: false,
          pendingEmail: null,
        ),
      );
    });
    return ok && state.user != null;
  }

  Future<void> signOut() async {
    final useCase = _signOut;
    if (useCase == null) return;
    await _run((current) async {
      final result = await useCase();
      return result.fold(
        (failure) => current.copyWith(failure: failure),
        (_) => current.copyWith(user: null, needsConfirmation: false),
      );
    });
  }
}
