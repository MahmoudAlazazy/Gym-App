import 'package:flutter_bloc/flutter_bloc.dart';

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

/// The end of a registration, as one immutable value.
class RegistrationState {
  const RegistrationState({
    this.result = RegistrationResult.failed,
    this.busy = false,
    this.failure,
  });

  const RegistrationState.initial() : this();

  final RegistrationResult result;
  final bool busy;
  final Object? failure;
}

/// Creates the account at the end of registration, not at the start.
///
/// The order matters: sign up, then store the answers, because the answers need
/// the session the sign-up returns. A retry after a failed answer-save does not
/// sign up again, so a second user can never appear from pressing the button
/// twice.
class RegistrationCubit extends Cubit<RegistrationState> {
  RegistrationCubit({
    required AuthCubit auth,
    required RegistrationDraft draft,
    SaveGoalAnswers? saveAnswers,
  })  : _auth = auth,
        _draft = draft,
        _saveAnswers = saveAnswers,
        super(const RegistrationState.initial());

  final AuthCubit _auth;
  final RegistrationDraft _draft;
  final SaveGoalAnswers? _saveAnswers;

  /// The failure the screen should explain: the sign-up's own reason when the
  /// account was not created, otherwise this cubit's (the answer save).
  Object? get failureReason => _auth.state.failure ?? state.failure;

  Future<RegistrationResult> submit(GoalAnswers answers) async {
    _draft.keepAnswers(answers);
    if (!_draft.hasCredentials) {
      emit(const RegistrationState());
      return RegistrationResult.failed;
    }

    if (_auth.state.user == null) {
      final signedUp = await _auth.signUp(
        email: _draft.email,
        password: _draft.password,
        fullName: _draft.fullName,
      );
      if (!signedUp) {
        emit(const RegistrationState());
        return RegistrationResult.failed;
      }
      if (_auth.state.needsConfirmation) {
        emit(const RegistrationState(
            result: RegistrationResult.needsConfirmation));
        return RegistrationResult.needsConfirmation;
      }
    }

    final save = _saveAnswers;
    if (save != null) {
      emit(const RegistrationState(busy: true));
      try {
        await save(answers);
      } catch (e) {
        // The account exists at this point. Keep the draft so the next press
        // only retries this save.
        emit(RegistrationState(failure: e));
        return RegistrationResult.failed;
      }
    }

    _draft.clear();
    emit(const RegistrationState(result: RegistrationResult.created));
    return RegistrationResult.created;
  }
}
