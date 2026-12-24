import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_cache.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/repositories/exercise_repository.dart';

/// The exercise catalogue over the FIT CLUB API.
///
/// The catalogue is reference data that changes on a deploy, so it reads
/// through the cache with the same thirty minute life the browse screen uses:
/// nothing in the app writes it, and there is no invalidation to get wrong.
class ApiExerciseDataSource implements ExerciseRepository {
  ApiExerciseDataSource(this._api);

  final CachedApiClient _api;

  static const Duration ttl = Duration(minutes: 30);

  @override
  Future<Result<List<Exercise>>> search({
    String? query,
    String? bodyPart,
    String? equipment,
    int limit = 60,
  }) =>
      Result.guard(() async {
        final data = await _api.get(
          '/api/v1/catalogue/exercises',
          query: {
            if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
            if (bodyPart != null && bodyPart.isNotEmpty) 'body_part': bodyPart,
            if (equipment != null && equipment.isNotEmpty)
              'equipment': equipment,
            'limit': limit,
          },
          ttl: ttl,
        );
        return _items(data).map(_toEntity).toList(growable: false);
      });

  @override
  Future<Result<Exercise>> byId(String id) => Result.guard(() async {
        final data =
            await _api.get('/api/v1/catalogue/exercises/$id', ttl: ttl);
        // The endpoint answers { exercise: {...} }; older shapes used { item }
        // or the row itself, and reading only one of them returns an empty
        // exercise that a plan row would then show.
        final Object? map = data is Map<Object?, Object?>
            ? (data['exercise'] ?? data['item'] ?? data)
            : data;
        if (map is! Map<Object?, Object?>) {
          throw AppException('Exercise $id was not found');
        }
        return _toEntity(_stringKeys(map));
      });

  @override
  Future<Result<({List<String> bodyParts, List<String> equipment})>>
      filters() => Result.guard(() async {
            final data = await _api.get('/api/v1/catalogue/meta', ttl: ttl);
            final map = data is Map<Object?, Object?>
                ? _stringKeys(data)
                : const <String, dynamic>{};
            return (
              bodyParts: _values(map['body_parts']),
              equipment: _values(map['equipment']),
            );
          });

  List<Map<String, dynamic>> _items(Object? data) {
    final rows = data is Map<Object?, Object?> ? data['items'] : data;
    if (rows is List) {
      return rows
          .whereType<Map<Object?, Object?>>()
          .map(_stringKeys)
          .toList(growable: false);
    }
    return const <Map<String, dynamic>>[];
  }

  /// The filter values are objects with a value and a count; the picker shows
  /// the raw values, which is what the catalogue stores and what it filters on.
  List<String> _values(Object? raw) {
    if (raw is! List) return const <String>[];
    final out = <String>{};
    for (final row in raw) {
      final value = row is Map<Object?, Object?> ? row['value'] : row;
      if (value is String && value.trim().isNotEmpty) out.add(value.trim());
    }
    final sorted = out.toList()..sort();
    return sorted;
  }

  Map<String, dynamic> _stringKeys(Map<Object?, Object?> row) =>
      row.map((key, value) => MapEntry('$key', value));

  Exercise _toEntity(Map<String, dynamic> row) => Exercise(
        id: row['id'] as String,
        name: row['name'] as String,
        bodyPart: row['body_part'] as String? ?? '',
        equipment: row['equipment'] as String? ?? '',
        targetMuscle: row['target_muscle'] as String? ?? '',
        secondaryMuscles:
            (row['secondary_muscles'] as List?)?.cast<String>() ?? const [],
        category: row['category'] as String? ?? 'strength',
        instructions:
            (row['instructions'] as List?)?.cast<String>() ?? const [],
        mediaPath: row['media_path'] as String?,
        sourceLicense: row['source_license'] as String? ?? 'MIT',
      );
}
