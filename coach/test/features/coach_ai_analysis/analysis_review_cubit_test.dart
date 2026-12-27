import 'package:fit_club_coach/features/coach_ai_analysis/presentation/analysis_review_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens with nothing to say', () async {
    final cubit = AnalysisReviewCubit();
    expect(cubit.state.sendingError, isNull);
    await cubit.close();
  });

  test('a send that did not go keeps its sentence until the next try', () async {
    final cubit = AnalysisReviewCubit()..failed('the review did not send');
    expect(cubit.state.sendingError, 'the review did not send');
    cubit.clearError();
    expect(cubit.state.sendingError, isNull);
    await cubit.close();
  });
}
