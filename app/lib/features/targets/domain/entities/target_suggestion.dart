import '../../../onboarding/domain/entities/goal_profile.dart';

/// The numbers the app suggests for a client, and the inputs it used.
///
/// Every field of the input is on the entity on purpose: the coach has to be
/// able to see why the app suggested 2,400 kcal before he approves it, and the
/// screen shows exactly these values.
class TargetSuggestion {
  const TargetSuggestion({
    required this.energyKcal,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    required this.inputs,
  });

  final int energyKcal;
  final int proteinG;
  final int carbG;
  final int fatG;
  final TargetInputs inputs;
}

class TargetInputs {
  const TargetInputs({
    required this.weightKg,
    this.goal,
    this.daysPerWeek,
    this.heightCm,
    this.age,
    this.usedFallbackWeight = false,
  });

  final double weightKg;
  final FitnessGoal? goal;
  final int? daysPerWeek;
  final double? heightCm;
  final int? age;

  /// True when the profile had no usable weight and the estimate used 75 kg,
  /// which the screen says out loud rather than hiding.
  final bool usedFallbackWeight;
}
