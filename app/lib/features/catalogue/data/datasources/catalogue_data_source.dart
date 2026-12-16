import '../../domain/entities/catalogue_exercise.dart';
import '../../../credits/domain/entities/exercise_attribution.dart';

/// What the catalogue repository needs, from whichever backend answers.
///
/// The catalogue is reference data: readable by anyone signed in, written by
/// nobody from the app. That is why it is the first read the app moves onto the
/// API: nothing here can leave a screen stale after a save.
abstract class CatalogueDataSource {
  Future<List<CatalogueExercise>> browse({
    String query,
    String? bodyPart,
    String? equipment,
    int limit,
  });

  Future<CatalogueExercise?> byId(String id);

  /// One row per data source the catalogue was built from: who it came from,
  /// the licence it carries, and the notice the licence asks to be shown.
  Future<List<ExerciseAttribution>> attributions();
}
