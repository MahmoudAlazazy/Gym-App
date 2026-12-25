import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/app_exception.dart';

/// The session's half of a password reset, as the screen uses it. An interface
/// so a test can stand in for the network.
abstract interface class ResetPasswordSource {
  bool get busy;
  Future<bool> requestPasswordReset(String email);
  Future<AppException?> verifyResetCode(String code);
  Future<AppException?> resetPassword({
    required String code,
    required String newPassword,
  });
}

/// Where the reset is: the address, the code, the new password, or done.
enum ResetStep { email, code, password, done }

/// The four steps of a password reset, and the lines each of them can fail on.
///
/// The text controllers and the clipboard stay with the widget; what is here is
/// which step is showing, what went wrong on it, and the calls that move it on.
class ResetPasswordState {
  const ResetPasswordState({
    this.step = ResetStep.email,
    this.showPassword = false,
    this.busy = false,
    this.problem,
    this.passwordProblem,
    this.confirmProblem,
    this.clipboardCode,
  });

  final ResetStep step;
  final bool showPassword;
  final bool busy;

  /// The line under the fields: the address was not one, the code was wrong,
  /// the server could not be reached.
  final String? problem;

  final String? passwordProblem;
  final String? confirmProblem;

  /// Six digits already on the clipboard, offered as a button on the code step.
  final String? clipboardCode;

  ResetPasswordState copyWith({
    ResetStep? step,
    bool? showPassword,
    bool? busy,
    String? problem,
    bool clearProblem = false,
    String? passwordProblem,
    bool clearPasswordProblem = false,
    String? confirmProblem,
    bool clearConfirmProblem = false,
    String? clipboardCode,
  }) =>
      ResetPasswordState(
        step: step ?? this.step,
        showPassword: showPassword ?? this.showPassword,
        busy: busy ?? this.busy,
        problem: clearProblem ? null : (problem ?? this.problem),
        passwordProblem:
            clearPasswordProblem ? null : (passwordProblem ?? this.passwordProblem),
        confirmProblem:
            clearConfirmProblem ? null : (confirmProblem ?? this.confirmProblem),
        clipboardCode: clipboardCode ?? this.clipboardCode,
      );
}

/// What asking for a new password ended in.
enum ResetOutcome { sent, badEmail, sendFailed, wrongCode, saved, failed }

/// The lines a step can fail on, in the language the screen is speaking. The
/// screen builds them, because they come from its localizations.
class ResetWords {
  const ResetWords({
    required this.enterEmail,
    required this.emailFailed,
    required this.codeLabel,
    required this.passwordTooShort,
    required this.passwordsDontMatch,
    required this.problemFor,
  });

  final String enterEmail;
  final String emailFailed;
  final String codeLabel;
  final String passwordTooShort;
  final String passwordsDontMatch;

  /// Why the server refused: a wrong code, or a server that could not be
  /// reached and should not be blamed on the digits.
  final String Function(AppException) problemFor;
}

class ResetPasswordCubit extends Cubit<ResetPasswordState> {
  ResetPasswordCubit({required this.session, required Stream<bool> busy})
      : super(ResetPasswordState(busy: session.busy)) {
    _watch = busy.listen(_onBusy);
  }

  final ResetPasswordSource session;
  late final StreamSubscription<bool> _watch;

  void _onBusy(bool busy) {
    if (!isClosed) emit(state.copyWith(busy: busy));
  }

  void togglePassword() => emit(state.copyWith(showPassword: !state.showPassword));

  /// Offers digits the coach has just copied. Never fills them in behind his
  /// back: the offer is a button.
  void offerClipboardCode(String? text, {required String Function(String) normalize}) {
    final code = normalize(text ?? '');
    if (code.length != 6 || code == state.clipboardCode) return;
    emit(state.copyWith(clipboardCode: code));
  }

  void useClipboardCode() => emit(state.copyWith(clearProblem: true));

  /// Sends the mail. A code already on the clipboard is offered once the step
  /// has moved, so the button appears with the field it fills.
  Future<ResetOutcome> sendCode(String email, ResetWords words) async {
    emit(state.copyWith(clearProblem: true));
    final address = email.trim();
    if (!address.contains('@') || !address.contains('.')) {
      emit(state.copyWith(problem: words.enterEmail));
      return ResetOutcome.badEmail;
    }
    final ok = await session.requestPasswordReset(address);
    if (isClosed) return ResetOutcome.failed;
    if (!ok) {
      emit(state.copyWith(problem: words.emailFailed));
      return ResetOutcome.sendFailed;
    }
    emit(state.copyWith(step: ResetStep.code, clearProblem: true));
    return ResetOutcome.sent;
  }

  /// Asks the server whether the digits are right before a password is asked
  /// for, so a wrong code costs one line rather than a form.
  Future<ResetOutcome> checkCode(String code, ResetWords words) async {
    emit(state.copyWith(clearProblem: true));
    if (code.length != 6) {
      emit(state.copyWith(problem: words.codeLabel));
      return ResetOutcome.wrongCode;
    }
    final failure = await session.verifyResetCode(code);
    if (isClosed) return ResetOutcome.failed;
    if (failure == null) {
      emit(state.copyWith(step: ResetStep.password, clearProblem: true));
      return ResetOutcome.saved;
    }
    emit(state.copyWith(problem: words.problemFor(failure)));
    return ResetOutcome.wrongCode;
  }

  /// Both new-password fields, checked here before anything is sent.
  Future<ResetOutcome> savePassword({
    required String code,
    required String password,
    required String confirm,
    required ResetWords words,
  }) async {
    emit(state.copyWith(
      passwordProblem: password.length < 6 ? words.passwordTooShort : null,
      clearPasswordProblem: password.length >= 6,
      confirmProblem: confirm == password ? null : words.passwordsDontMatch,
      clearConfirmProblem: confirm == password,
    ));
    if (state.passwordProblem != null || state.confirmProblem != null) {
      return ResetOutcome.failed;
    }
    final failure = await session.resetPassword(code: code, newPassword: password);
    if (isClosed) return ResetOutcome.failed;
    if (failure != null) {
      emit(state.copyWith(problem: words.problemFor(failure)));
      return ResetOutcome.failed;
    }
    emit(state.copyWith(step: ResetStep.done, clearProblem: true));
    return ResetOutcome.saved;
  }

  @override
  Future<void> close() async {
    await _watch.cancel();
    return super.close();
  }
}
