import '../../../../core/network/api_cache.dart';
import '../../domain/entities/program_summary.dart';
import 'program_catalogue_data_source.dart';

/// The program catalogue over the API, read through the cache.
///
/// The catalogue changes when the club publishes a program, which is a deploy,
/// so a short time to live is honest: a new program shows up on its own within
/// a minute, and a filter tapped twice costs one request.
class ApiProgramCatalogueDataSource implements ProgramCatalogueDataSource {
  ApiProgramCatalogueDataSource(this._api);

  final CachedApiClient _api;

  static const Duration ttl = Duration(minutes: 1);

  @override
  Future<ProgramPage> browse({
    String query = '',
    String? level,
    String? equipment,
    String? goal,
    int page = 1,
    int limit = 50,
  }) async {
    final data = await _api.get(
      '/api/v1/programs/catalogue',
      query: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (level != null && level.isNotEmpty) 'level': level,
        if (equipment != null && equipment.isNotEmpty) 'equipment': equipment,
        if (goal != null && goal.isNotEmpty) 'goal': goal,
        'page': page,
        'limit': limit,
      },
      ttl: ttl,
    );
    final map = data is Map<Object?, Object?>
        ? data.map((key, value) => MapEntry('$key', value))
        : const <String, dynamic>{};
    final rows = map['items'];
    final items = <ProgramSummary>[
      if (rows is List)
        for (final row in rows)
          if (row is Map<Object?, Object?>) _map(row),
    ];
    return ProgramPage(
      items: items,
      total:
          (map['total'] is num) ? (map['total'] as num).toInt() : items.length,
      hasMore: map['has_more'] == true,
    );
  }

  ProgramSummary _map(Map<Object?, Object?> row) {
    final muscles = row['muscles'];
    return ProgramSummary(
      id: '${row['id']}',
      split: (row['split'] as String?) ?? '',
      title: (row['title'] as String?) ?? '',
      routineCount: row['routine_count'] is num
          ? (row['routine_count'] as num).toInt()
          : 0,
      level: (row['level'] as String?)?.trim().isEmpty == true
          ? null
          : row['level'] as String?,
      equipment: (row['equipment'] as String?)?.trim().isEmpty == true
          ? null
          : row['equipment'] as String?,
      goal: (row['goal'] as String?)?.trim().isEmpty == true
          ? null
          : row['goal'] as String?,
      muscles: [
        if (muscles is List)
          for (final m in muscles) '$m',
      ],
    );
  }
}
