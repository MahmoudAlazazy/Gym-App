import '../../../../core/network/api_client.dart';
import '../../domain/entities/food_hit.dart';
import '../../domain/food_search_source.dart';

/// Searching the food catalogue over the FIT CLUB API.
///
/// This is the real catalogue (USDA FoodData Central loaded into `api.foods`),
/// not a copy in the app: the search is the server's, so the numbers the client
/// logs are the numbers the club holds.
class ApiFoodSearch implements FoodSearchSource {
  const ApiFoodSearch(this._api);

  final ApiClient _api;

  static double _num(Object? v) =>
      v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);
  static double? _opt(Object? v) =>
      v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

  @override
  Future<List<FoodHit>> call(String query, {int limit = 25}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final data = await _api
        .get('/api/v1/catalogue/foods', query: {'q': trimmed, 'limit': limit});
    final items = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
        : const <dynamic>[];
    return [
      for (final raw in items.whereType<Map<String, dynamic>>())
        FoodHit(
          id: raw['id'] as String,
          name: raw['name'] as String? ?? '',
          nameAr: raw['name_ar'] as String?,
          barcode: raw['barcode'] as String?,
          kcalPer100: _num(raw['kcal']),
          proteinPer100: _num(raw['protein_g']),
          carbsPer100: _num(raw['carbs_g']),
          fatPer100: _num(raw['fat_g']),
          fibrePer100: _opt(raw['fibre_g']),
        ),
    ];
  }
}
