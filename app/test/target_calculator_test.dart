// The suggestion formula: the numbers, and the reasons they move.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/targets/domain/target_calculator.dart';

void main() {
  test('a 4-day week at 80 kg building muscle lands where the rule says', () {
    final s = TargetCalculator.suggest(
      weightKg: 80,
      goal: FitnessGoal.buildMuscle,
      daysPerWeek: 4,
    );
    // 80 x (30 + 3.6) = 2688, +10% = 2957
    expect(s.energyKcal, 2957);
    expect(s.proteinG, 144); // 80 x 1.8
    expect(s.fatG, 82); // 25% of 2957 / 9
    expect(s.inputs.weightKg, 80);
    expect(s.inputs.usedFallbackWeight, isFalse);
  });

  test('losing weight cuts 20% and raises protein', () {
    final s = TargetCalculator.suggest(
      weightKg: 80,
      goal: FitnessGoal.loseWeight,
      daysPerWeek: 4,
    );
    expect(s.energyKcal, 2150); // 2688 x 0.8
    expect(s.proteinG, 160); // 80 x 2.0
    expect(s.carbG, greaterThan(0));
  });

  test('no weight on file falls back to 75 kg and says so', () {
    final s = TargetCalculator.suggest(
        weightKg: null, goal: FitnessGoal.generalFitness);
    expect(s.inputs.weightKg, 75);
    expect(s.inputs.usedFallbackWeight, isTrue);
  });

  test('a typo weight is treated as no weight', () {
    final s =
        TargetCalculator.suggest(weightKg: 800, goal: FitnessGoal.getInShape);
    expect(s.inputs.usedFallbackWeight, isTrue);
    expect(s.inputs.weightKg, 75);
  });

  test('more training days means more energy', () {
    final three = TargetCalculator.suggest(weightKg: 80, daysPerWeek: 3);
    final six = TargetCalculator.suggest(weightKg: 80, daysPerWeek: 6);
    expect(six.energyKcal, greaterThan(three.energyKcal));
  });

  test('no goal leaves maintenance alone', () {
    final s = TargetCalculator.suggest(weightKg: 80, daysPerWeek: 4);
    expect(s.energyKcal, 2688);
  });
}
