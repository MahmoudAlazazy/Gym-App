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

/// What one registration attempt is doing, and how the last one ended. Every
/// field is read-only.
class RegistrationState {
  const RegistrationState({
    this.result = RegistrationResult.failed,
    this.busy = false,
    this.failure,
  });

  final RegistrationResult result;

  /// True from the first press until the answer is in, so a second press is
  /// ignored instead of creating a second account.
  final bool busy;

  /// What the answer save answered with, when it is the part that failed.
  final Object? failure;

  RegistrationState copyWith({
    RegistrationResult? result,
    bool? busy,
    Object? failure = _keep,
  }) =>
      RegistrationState(
        result: result ?? this.result,
        busy: busy ?? this.busy,
        failure: identical(failure, _keep) ? this.failure : failure,
      );

  @override
  bool operator ==(Object other) =>
      other is RegistrationState &&
      other.result == result &&
      other.busy == busy &&
      other.failure == failure;

  @override
  int get hashCode => Object.hash(result, busy, failure);
}

/// One value that means "leave this field as it is", so a copy can clear the
/// nullable failure.
const Object _keep = Object();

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
        super(const RegistrationState());

  final AuthCubit _auth;
  final RegistrationDraft _draft;
  final SaveGoalAnswers? _saveAnswers;

  /// The failure the screen should explain: the sign-up's own reason when the
  /// account was not created, otherwise this cubit's (the answer save).
  Object? get failureReason => _auth.state.failure ?? state.failure;

  Future<RegistrationResult> submit(GoalAnswers answers) async {
    if (state.busy) return state.result;
    emit(state.copyWith(result: RegistrationResult.failed, busy: true));
    _draft.keepAnswers(answers);
    if (!_draft.hasCredentials) {
      emit(state.copyWith(busy: false));
      return state.result;
    }

    if (_auth.state.user == null) {
      final signedUp = await _auth.signUp(
        email: _draft.email,
        password: _draft.password,
        fullName: _draft.fullName,
      );
      if (!signedUp) {
        emit(state.copyWith(busy: false));
        return state.result;
      }
      if (_auth.state.needsConfirmation) {
        emit(state.copyWith(
            result: RegistrationResult.needsConfirmation, busy: false));
        return state.result;
      }
    }

    final save = _saveAnswers;
    if (save != null) {
      try {
        await save(answers);
      } catch (error) {
        // The account exists at this point. Keep the draft so the next press
        // only retries this save.
        emit(state.copyWith(busy: false, failure: error));
        return state.result;
      }
    }

    _draft.clear();
    emit(state.copyWith(result: RegistrationResult.created, busy: false));
    return state.result;
  }
}
