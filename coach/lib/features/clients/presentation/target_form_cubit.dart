import 'package:flutter_bloc/flutter_bloc.dart';

/// The numbers on a client's target card: what they read, and the one line that
/// says why they cannot be saved.
///
/// The five fields stay with the widget; what is here is the rule that decides
/// whether they add up to a target.
class TargetFormState {
  const TargetFormState({this.error});

  final String? error;

  TargetFormState copyWith({String? error, bool clearError = false}) =>
      TargetFormState(error: clearError ? null : (error ?? this.error));
}

/// Why a set of targets was refused, in the screen's words.
enum TargetProblem { missingNumber, kcalRange, macroRange }

class TargetFormCubit extends Cubit<TargetFormState> {
  TargetFormCubit() : super(const TargetFormState());

  void clear() => emit(const TargetFormState());

  void failed(String message) => emit(TargetFormState(error: message));

  /// The card's own rules, unchanged: every number typed, energy between 500
  /// and 8000, and each macro inside the range a person can actually eat.
  TargetProblem? problem({
    required int? kcal,
    required int? protein,
    required int? carb,
    required int? fat,
    required int? fibre,
  }) {
    if (kcal == null || protein == null || carb == null || fat == null) {
      return TargetProblem.missingNumber;
    }
    if (kcal < 500 || kcal > 8000) return TargetProblem.kcalRange;
    if (protein < 0 ||
        protein > 500 ||
        carb < 0 ||
        carb > 1000 ||
        fat < 0 ||
        fat > 400 ||
        (fibre != null && (fibre < 0 || fibre > 200))) {
      return TargetProblem.macroRange;
    }
    return null;
  }
}
