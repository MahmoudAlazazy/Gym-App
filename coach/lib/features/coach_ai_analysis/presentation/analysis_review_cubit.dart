import 'package:flutter_bloc/flutter_bloc.dart';

/// What the review card says when it could not be sent.
class AnalysisReviewState {
  const AnalysisReviewState({this.sendingError});

  /// The line under the send button: a decision is missing, or the send did not
  /// go.
  final String? sendingError;

  AnalysisReviewState copyWith({String? sendingError, bool clearError = false}) =>
      AnalysisReviewState(sendingError: clearError ? null : (sendingError ?? this.sendingError));
}

class AnalysisReviewCubit extends Cubit<AnalysisReviewState> {
  AnalysisReviewCubit() : super(const AnalysisReviewState());

  void failed(String message) => emit(AnalysisReviewState(sendingError: message));

  void clearError() => emit(const AnalysisReviewState());
}
