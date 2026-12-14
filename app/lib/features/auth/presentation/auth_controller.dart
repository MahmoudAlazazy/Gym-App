import '../../../core/state/controller.dart';
import '../domain/entities/app_user.dart';
import '../domain/usecases/auth_usecases.dart';

/// Session state for the whole app: who is signed in, and the three actions
/// that change it. It calls use cases and nothing else.
class AuthController extends Controller {
  AuthController({
    LoadCurrentUser? loadCurrentUser,
    SignIn? signIn,
    SignUp? signUp,
    SignOut? signOut,
  })  : _loadCurrentUser = loadCurrentUser,
        _signIn = signIn,
        _signUp = signUp,
        _signOut = signOut;

  final LoadCurrentUser? _loadCurrentUser;
  final SignIn? _signIn;
  final SignUp? _signUp;
  final SignOut? _signOut;

  AppUser? _user;
  bool _needsConfirmation = false;

  AppUser? get user => _user;

  /// True after a sign-up that produced no session: the app has to tell the
  /// person to confirm the address instead of opening the home screen.
  bool get needsConfirmation => _needsConfirmation;

  /// With no use cases there is no backend; the app runs on fixtures.
  bool get isDemo => _loadCurrentUser == null;

  /// True when this build has somewhere to send a new account. A screen must
  /// ask this rather than assume: with no use case the answer comes back false
  /// and means "not configured", which is not the same as "the server said no".
  bool get canSignUp => _signUp != null;

  Future<bool> restore() async {
    final useCase = _loadCurrentUser;
    if (useCase == null) return false;
    final ok = await run(() async {
      _user = await useCase();
    });
    return ok;
  }

  Future<bool> signIn({required String email, required String password}) async {
    final useCase = _signIn;
    if (useCase == null) return false;
    _needsConfirmation = false;
    final ok = await run(() async {
      _user = await useCase(email: email, password: password);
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
    final ok = await run(() async {
      final outcome = await useCase(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
      );
      _user = outcome.user;
      _needsConfirmation = outcome.needsConfirmation;
    });
    return ok;
  }

  Future<void> signOut() async {
    final useCase = _signOut;
    if (useCase == null) return;
    await run(() async {
      await useCase();
      _user = null;
      _needsConfirmation = false;
    });
  }
}
