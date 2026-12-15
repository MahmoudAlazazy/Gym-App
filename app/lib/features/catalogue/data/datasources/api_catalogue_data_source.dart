import '../../../../core/network/api_cache.dart';
import '../../domain/entities/catalogue_exercise.dart';
import 'catalogue_data_source.dart';

/// The catalogue over the FIT CLUB API, read through the cache.
///
/// The catalogue changes when someone reseeds it, which is a deploy, so a long
/// time to live is honest: thirty minutes of memory for a list, and the same
/// for a single row. Nothing in the app writes it, so there is no invalidation
/// to get wrong.
class ApiCatalogueDataSource implements CatalogueDataSource {
  ApiCatalogueDataSource(this._api);

  final CachedApiClient _api;

  static const Duration ttl = Duration(minutes: 30);

  @override
  Future<List<CatalogueExercise>> browse({
    String query = '',
    String? bodyPart,
    String? equipment,
    int limit = 50,
  }) async {
    final data = await _api.get(
      '/api/v1/catalogue/exercises',
      query: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (bodyPart != null && bodyPart.isNotEmpty) 'body_part': bodyPart,
        if (equipment != null && equipment.isNotEmpty) 'equipment': equipment,
        'limit': limit,
      },
      ttl: ttl,
    );
    return _items(data).map(_map).toList(growable: false);
  }

  @override
  Future<CatalogueExercise?> byId(String id) async {
    final data = await _api.get('/api/v1/catalogue/exercises/$id', ttl: ttl);
    final Object? map = data is Map<Object?, Object?> ? (data['item'] ?? data) : data;
    if (map is! Map<Object?, Object?>) return null;
    return _map(map.map((key, value) => MapEntry('$key', value)));
  }

  List<Map<String, dynamic>> _items(Object? data) {
    final rows = data is Map<Object?, Object?> ? data['items'] : data;
    if (rows is List) {
      return rows
          .whereType<Map<Object?, Object?>>()
          .map((row) => row.map((key, value) => MapEntry('$key', value)))
          .toList(growable: false);
    }
    return const <Map<String, dynamic>>[];
  }

  CatalogueExercise _map(Map<String, dynamic> row) {
    return CatalogueExercise(
      id: '${row['id']}',
      name: (row['name'] as String?) ?? '',
      bodyPart: (row['body_part'] as String?) ?? '',
      equipment: (row['equipment'] as String?) ?? '',
      targetMuscle: row['target_muscle'] as String?,
      secondaryMuscles:
          (row['secondary_muscles'] as List?)?.map((e) => '$e').toList(growable: false) ?? const [],
      instructions: (row['instructions'] as List?)?.map((e) => '$e').toList(growable: false) ?? const [],
      mediaUrl: row['media_path'] as String?,
      category: row['category'] as String?,
    );
  }
}
