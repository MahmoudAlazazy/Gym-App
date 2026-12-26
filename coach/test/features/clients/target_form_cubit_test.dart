import 'package:fit_club_coach/features/clients/presentation/target_form_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens with nothing to say', () async {
    final cubit = TargetFormCubit();
    expect(cubit.state.error, isNull);
    await cubit.close();
  });

  test('every number has to be typed', () async {
    final cubit = TargetFormCubit();
    expect(
      cubit.problem(kcal: null, protein: 100, carb: 200, fat: 60, fibre: null),
      TargetProblem.missingNumber,
    );
    await cubit.close();
  });

  test('energy has a floor and a ceiling', () async {
    final cubit = TargetFormCubit();
    expect(cubit.problem(kcal: 400, protein: 100, carb: 200, fat: 60, fibre: null),
        TargetProblem.kcalRange);
    expect(cubit.problem(kcal: 9000, protein: 100, carb: 200, fat: 60, fibre: null),
        TargetProblem.kcalRange);
    await cubit.close();
  });

  test('each macro has its own range, and fibre is optional', () async {
    final cubit = TargetFormCubit();
    expect(cubit.problem(kcal: 2200, protein: 600, carb: 200, fat: 60, fibre: null),
        TargetProblem.macroRange);
    expect(cubit.problem(kcal: 2200, protein: 150, carb: 220, fat: 70, fibre: 30), isNull);
    expect(cubit.problem(kcal: 2200, protein: 150, carb: 220, fat: 70, fibre: 300),
        TargetProblem.macroRange);
    await cubit.close();
  });

  test('a refusal keeps its sentence until the next try', () async {
    final cubit = TargetFormCubit()..failed('the numbers are required');
    expect(cubit.state.error, 'the numbers are required');
    cubit.clear();
    expect(cubit.state.error, isNull);
    await cubit.close();
  });
}
