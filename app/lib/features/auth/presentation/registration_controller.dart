import '../../../core/state/controller.dart';
import '../../onboarding/domain/entities/goal_profile.dart';
import '../../onboarding/domain/usecases/goal_usecases.dart';
import '../domain/registration_draft.dart';
import 'auth_cubit.dart';

/// How a registration ended.
enum RegistrationResult {
  /// The account exists and the questionnaire answers are stored.
  created,

  /// The server wants the address confirmed first; no session yet.
  needsConfirmation,

  /// Nothing was created, or the account exists but the answers did not save.
  failed,
}

/// Creates the account at the end of registration, not at the start.
///
/// The order matters: sign up, then store the answers, because the answers need
/// the session the sign-up returns. A retry after a failed answer-save does not
/// sign up again, so a second user can never appear from pressing the button
/// twice.
class RegistrationController extends Controller {
  RegistrationController({
    required AuthCubit auth,
    required RegistrationDraft draft,
    SaveGoalAnswers? saveAnswers,
  })  : _auth = auth,
        _draft = draft,
        _saveAnswers = saveAnswers;

  final AuthCubit _auth;
  final RegistrationDraft _draft;
  final SaveGoalAnswers? _saveAnswers;

  RegistrationResult _result = RegistrationResult.failed;

  RegistrationResult get result => _result;

  /// The failure the screen should explain: the sign-up's own reason when the
  /// account was not created, otherwise this controller's (the answer save).
  Object? get failureReason => _auth.state.failure ?? failure;

  Future<RegistrationResult> submit(GoalAnswers answers) async {
    _result = RegistrationResult.failed;
    _draft.keepAnswers(answers);
    if (!_draft.hasCredentials) {
      notifyListeners();
      return _result;
    }

    if (_auth.state.user == null) {
      final signedUp = await _auth.signUp(
        email: _draft.email,
        password: _draft.password,
        fullName: _draft.fullName,
      );
      if (!signedUp) {
        notifyListeners();
        return _result;
      }
      if (_auth.state.needsConfirmation) {
        _result = RegistrationResult.needsConfirmation;
        notifyListeners();
        return _result;
      }
    }

    final save = _saveAnswers;
    if (save != null) {
      final stored = await run(() => save(answers));
      if (!stored) {
        // The account exists at this point. Keep the draft so the next press
        // only retries this save.
        notifyListeners();
        return _result;
      }
    }

    _draft.clear();
    _result = RegistrationResult.created;
    notifyListeners();
    return _result;
  }
}
