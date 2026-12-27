import '../../onboarding/domain/entities/goal_profile.dart';
import 'entities/target_suggestion.dart';

/// The offline preview: a starting set of calories for a build with no server.
///
/// This is NOT the product's rule. The server works the numbers out (Mifflin-St
/// Jeor plus the activity factor and the goal adjustment, in
/// backend/src/routes/client.ts) and the targets screen shows what it returns;
/// this calculator is only reached when there is no backend to ask, which is the
/// demo build. Keeping one rule in two places is what produced two calorie
/// targets for one client, so nothing on a connected build may call this.
///
/// The method, in one place so it can be argued with:
///   1. Maintenance energy = body weight in kg x a factor of 30 plus 0.9 per
///      training day, so a 4-day week counts 33.6 and a 6-day week 35.4. That is
///      the usual gym rule of thumb (roughly 30 to 35 kcal per kg), made
///      explicit in the days-per-week answer instead of guessed.
///   2. The goal moves it: lose weight -20%, get in shape -10%, build muscle +10%,
///      general fitness unchanged. No goal means no adjustment.
///   3. Protein is 2.0 g per kg when losing weight and 1.8 otherwise, because
///      protein is what protects muscle in a deficit.
///   4. Fat is 25% of the calories. Carbohydrate is whatever is left.
///
/// It is a suggestion, never a target: it reaches the database with
/// source = 'suggested' and no approval, and only the coach's approval makes it
/// the client's target (the current_nutrition_target view reads approved rows
/// only). No weight on file means 75 kg, flagged on the inputs.
abstract final class TargetCalculator {
  static const double fallbackWeightKg = 75;
  static const double minWeightKg = 30;
  static const double maxWeightKg = 350;

  static TargetSuggestion suggest({
    required double? weightKg,
    FitnessGoal? goal,
    int? daysPerWeek,
    double? heightCm,
    int? age,
  }) {
    final usable =
        weightKg != null && weightKg >= minWeightKg && weightKg <= maxWeightKg;
    final weight = usable ? weightKg : fallbackWeightKg;
    final days = (daysPerWeek ?? 3).clamp(1, 7);
    final factor = 30 + 0.9 * days;

    var kcal = weight * factor;
    kcal *= switch (goal) {
      FitnessGoal.loseWeight => 0.80,
      FitnessGoal.getInShape => 0.90,
      FitnessGoal.buildMuscle => 1.10,
      FitnessGoal.generalFitness => 1.0,
      null => 1.0,
    };

    final proteinPerKg = goal == FitnessGoal.loseWeight ? 2.0 : 1.8;
    final protein = weight * proteinPerKg;
    final fat = kcal * 0.25 / 9; // 9 kcal per gram of fat
    final carb = (kcal - protein * 4 - fat * 9) / 4; // 4 kcal per gram

    return TargetSuggestion(
      energyKcal: kcal.round(),
      proteinG: protein.round(),
      carbG: carb < 0 ? 0 : carb.round(),
      fatG: fat.round(),
      inputs: TargetInputs(
        weightKg: weight,
        goal: goal,
        daysPerWeek: daysPerWeek,
        heightCm: heightCm,
        age: age,
        usedFallbackWeight: !usable,
      ),
    );
  }
}
