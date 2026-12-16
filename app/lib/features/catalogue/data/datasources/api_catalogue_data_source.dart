import '../../../../core/network/api_cache.dart';
import '../../../../core/network/api_config.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../../../credits/domain/entities/exercise_attribution.dart';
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
    // The endpoint answers { exercise: {...} }; older shapes used { item: {...} }
    // or the row itself. Reading only one of them silently returned an empty
    // exercise, which is what a plan row would have shown.
    final Object? map = data is Map<Object?, Object?>
        ? (data['exercise'] ?? data['item'] ?? data)
        : data;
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

  /// A media path from the API is a path on our own host, so it is turned into
  /// a full URL here: the screens hand it straight to Image.network and the
  /// video player, which need something they can fetch.
  String? _url(Object? raw) {
    final path = raw is String ? raw.trim() : '';
    if (path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = ApiConfig.normalizedBaseUrl;
    return path.startsWith('/') ? '$base$path' : '$base/$path';
  }

  List<String> _strings(Object? raw) =>
      (raw as List?)?.map((e) => '$e').where((e) => e.isNotEmpty).toList(growable: false) ?? const [];

  Map<String, double>? _muscleMap(Object? raw) {
    if (raw is! Map) return null;
    final out = <String, double>{};
    raw.forEach((key, value) {
      final n = value is num ? value.toDouble() : double.tryParse('$value');
      if (n != null) out['$key'] = n;
    });
    return out.isEmpty ? null : out;
  }

  CatalogueExercise _map(Map<String, dynamic> row) {
    return CatalogueExercise(
      id: '${row['id']}',
      name: (row['name'] as String?) ?? '',
      nameAr: row['name_ar'] as String?,
      bodyPartAr: row['body_part_ar'] as String?,
      equipmentAr: row['equipment_ar'] as String?,
      targetMuscleAr: row['target_muscle_ar'] as String?,
      bodyPart: (row['body_part'] as String?) ?? '',
      equipment: (row['equipment'] as String?) ?? '',
      targetMuscle: row['target_muscle'] as String?,
      secondaryMuscles: _strings(row['secondary_muscles']),
      secondaryMusclesAr: _strings(row['secondary_muscles_ar']),
      instructions: _strings(row['instructions']),
      instructionsAr: _strings(row['instructions_ar']),
      description: row['description'] as String?,
      descriptionAr: row['description_ar'] as String?,
      mediaUrl: _url(row['media_path']),
      mediaClipUrl: _url(row['media_clip_path']),
      muscleMap: _muscleMap(row['muscle_map']),
      isVariant: row['is_variant'] == true,
      category: row['category'] as String?,
    );
  }

  @override
  Future<List<ExerciseAttribution>> attributions() async {
    final data = await _api.get('/api/v1/catalogue/terms', ttl: ttl);
    final items = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
        : const <dynamic>[];
    return [
      for (final row in items.whereType<Map<String, dynamic>>())
        ExerciseAttribution(
          source: '${row['source'] ?? ''}',
          licence: '${row['source_license'] ?? ''}',
          notice: (row['attribution'] as String?)?.trim().isEmpty ?? true
              ? null
              : (row['attribution'] as String).trim(),
        ),
    ];
  }
}
