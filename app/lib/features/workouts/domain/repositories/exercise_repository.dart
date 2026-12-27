import '../../../../core/result/result.dart';
import '../entities/exercise.dart';

/// Read-only catalogue access. Every role reads; nobody writes from the app.
abstract interface class ExerciseRepository {
  Future<Result<List<Exercise>>> search({
    String? query,
    String? bodyPart,
    String? equipment,
    int limit = 60,
  });

  Future<Result<Exercise>> byId(String id);

  /// Filter values for the picker, taken from the seeded rows.
  Future<Result<({List<String> bodyParts, List<String> equipment})>> filters();
}
