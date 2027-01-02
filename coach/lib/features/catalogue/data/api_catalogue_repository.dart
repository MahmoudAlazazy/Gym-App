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
      // The API pages by `page` and rejects a key it does not know: an `offset`
      // here came back as a 400, and the picker then said the catalogue did not
      // load. The offset this repository takes is turned into the page the API
      // understands.
      'page': limit <= 0 ? 1 : (offset ~/ limit) + 1,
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
