import '../../domain/entities/nutrition_target.dart';
import '../../domain/entities/target_suggestion.dart';
import '../../domain/entities/targets_view.dart';

/// What a target source has to answer, whoever is behind it.
///
/// Two facts are kept apart on purpose: the approved target the client is on,
/// and a suggestion, which is only a suggestion until a coach approves it.
abstract interface class TargetsDataSource {
  Future<TargetsView> current(String clientId);

  Future<NutritionTarget> suggest(String clientId, TargetSuggestion suggestion);

  Future<NutritionTarget> accept({
    required int energyKcal,
    required int proteinG,
    required int carbG,
    required int fatG,
  });
}
