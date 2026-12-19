import '../../../core/network/api_client.dart';
import '../domain/catalogue_exercise.dart';
import 'catalogue_repository.dart';

class ApiCatalogueRepository implements CatalogueRepository {
  ApiCatalogueRepository(this._api);

  final ApiClient _api;

  @override
  Future<CataloguePage> loadExercises({
    String query = '',
    String? bodyPart,
    int limit = 40,
    int offset = 0,
  }) async {
    final data = await _api.get('/api/v1/catalogue/exercises', query: {
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (bodyPart != null && bodyPart.isNotEmpty) 'body_part': bodyPart,
      'limit': limit,
      'offset': offset,
    });
    final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
    final rows = map['items'];
    final items = <CatalogueExercise>[
      if (rows is List)
        for (final row in rows)
          if (row is Map<String, dynamic>) CatalogueExercise.fromJson(row),
    ];
    final total =
        int.tryParse('${map['total'] ?? items.length}') ?? items.length;
    return CataloguePage(items: items, total: total);
  }
}
