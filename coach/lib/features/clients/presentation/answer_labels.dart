import '../../../l10n/generated/app_localizations.dart';

/// The database spellings, written the way a person reads them. An unknown or
/// missing value returns null so the row can say "not answered" instead of
/// showing a raw key.
abstract final class AnswerLabels {
  static String? goal(AppLocalizations l, String? value) => switch (value) {
        'lose_weight' => l.goalLoseWeight,
        'build_muscle' => l.goalBuildMuscle,
        'get_in_shape' => l.goalGetInShape,
        'general_fitness' => l.goalGeneralFitness,
        _ => null,
      };

  static String? level(AppLocalizations l, String? value) => switch (value) {
        'beginner' => l.levelBeginner,
        'intermediate' => l.levelIntermediate,
        'advanced' => l.levelAdvanced,
        _ => null,
      };

  static String? place(AppLocalizations l, String? value) => switch (value) {
        'gym' => l.placeGym,
        'home' => l.placeHome,
        _ => null,
      };

  static String? timeOfDay(AppLocalizations l, String? value) => switch (value) {
        'morning' => l.timeMorning,
        'afternoon' => l.timeAfternoon,
        'evening' => l.timeEvening,
        _ => null,
      };
}
