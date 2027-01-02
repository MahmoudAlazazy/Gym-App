import '../../../../core/network/api_cache.dart';
import '../../../../core/network/media_url.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../../domain/entities/catalogue_filters.dart';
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
    String? target,
    int limit = 50,
    int page = 1,
  }) async {
    final data = await _api.get(
      '/api/v1/catalogue/exercises',
      query: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (bodyPart != null && bodyPart.isNotEmpty) 'body_part': bodyPart,
        if (equipment != null && equipment.isNotEmpty) 'equipment': equipment,
        if (target != null && target.isNotEmpty) 'target_muscle': target,
        'limit': limit,
        'page': page,
      },
      ttl: ttl,
    );
    return _items(data).map(_map).toList(growable: false);
  }

  @override
  Future<int> count(
      {String query = '',
      String? bodyPart,
      String? equipment,
      String? target}) async {
    // One row is enough: the answer carries the total for the whole filter.
    final data = await _api.get(
      '/api/v1/catalogue/exercises',
      query: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (bodyPart != null && bodyPart.isNotEmpty) 'body_part': bodyPart,
        if (equipment != null && equipment.isNotEmpty) 'equipment': equipment,
        if (target != null && target.isNotEmpty) 'target_muscle': target,
        'limit': 1,
      },
      ttl: ttl,
    );
    final map = data is Map<Object?, Object?> ? data : const <String, Object?>{};
    final total = map['total'];
    if (total is num) return total.toInt();
    return int.tryParse('$total') ?? 0;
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

  /// The filter values, each row {value, label_ar, count}. Only the code is
  /// kept: it is what the catalogue stores and what it filters on, and the
  /// screens turn it into words with their own map.
  @override
  Future<CatalogueFilters> filters() async {
    final data = await _api.get('/api/v1/catalogue/meta', ttl: ttl);
    final map = data is Map<Object?, Object?>
        ? data.map((key, value) => MapEntry('$key', value))
        : const <String, dynamic>{};
    return CatalogueFilters(
      bodyParts: _values(map['body_parts']),
      equipment: _values(map['equipment']),
      targetMuscles: _values(map['target_muscles']),
    );
  }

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
  /// A stored path as a link, through the one rule for every media link.
  String? _url(Object? raw) => mediaUrl(raw);

  List<String> _strings(Object? raw) =>
      (raw as List?)
          ?.map((e) => '$e')
          .where((e) => e.isNotEmpty)
          .toList(growable: false) ??
      const [];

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
}
