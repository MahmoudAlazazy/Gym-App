import 'package:flutter_bloc/flutter_bloc.dart';

/// The last step of a registration: six digits, a button, and what the server
/// said about them.
///
/// The code field and the clipboard stay with the widget; what is here is the
/// wait, the line under the field, and the offer to paste.
class VerifyEmailState {
  const VerifyEmailState({this.busy = false, this.problem, this.clipboardCode});

  final bool busy;

  /// Why the code was not taken: it was not six digits, or the server refused
  /// it.
  final String? problem;

  /// Six digits already on the clipboard, offered as a button.
  final String? clipboardCode;

  VerifyEmailState copyWith({
    bool? busy,
    String? problem,
    bool clearProblem = false,
    String? clipboardCode,
  }) =>
      VerifyEmailState(
        busy: busy ?? this.busy,
        problem: clearProblem ? null : (problem ?? this.problem),
        clipboardCode: clipboardCode ?? this.clipboardCode,
      );
}

/// What sending the code ended in.
enum VerifyEmailResult { accepted, rejected, notSixDigits }

class VerifyEmailCubit extends Cubit<VerifyEmailState> {
  VerifyEmailCubit({required this.verify}) : super(const VerifyEmailState());

  /// Asks the server whether the digits are right.
  final Future<bool> Function(String code) verify;

  /// Offers digits the coach has just copied. Never fills them in behind his
  /// back: the offer is a button.
  void offerClipboardCode(String? text, {required String Function(String) normalize}) {
    final code = normalize(text ?? '');
    if (code.length != 6 || code == state.clipboardCode) return;
    emit(state.copyWith(clipboardCode: code));
  }

  void useClipboardCode() => emit(state.copyWith(clearProblem: true));

  Future<VerifyEmailResult> submit(
    String text, {
    required String Function(String) normalize,
    required String notSixDigitsMessage,
    required String rejectedMessage,
  }) async {
    if (state.busy) return VerifyEmailResult.rejected;
    final code = normalize(text);
    if (code.length != 6) {
      emit(state.copyWith(problem: notSixDigitsMessage));
      return VerifyEmailResult.notSixDigits;
    }
    emit(state.copyWith(busy: true, clearProblem: true));
    final ok = await verify(code);
    if (isClosed) return VerifyEmailResult.rejected;
    emit(state.copyWith(busy: false, problem: ok ? null : rejectedMessage, clearProblem: ok));
    return ok ? VerifyEmailResult.accepted : VerifyEmailResult.rejected;
  }
}
