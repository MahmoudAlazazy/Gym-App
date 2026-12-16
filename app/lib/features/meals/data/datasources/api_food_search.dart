import '../../../../core/network/api_client.dart';

/// One food from the club's own catalogue, with the numbers it is sold with:
/// every value is per 100 g, which is how the catalogue stores them and how the
/// screen shows them before the client picks a weight.
class FoodHit {
  const FoodHit({
    required this.id,
    required this.name,
    this.nameAr,
    this.barcode,
    required this.kcalPer100,
    required this.proteinPer100,
    required this.carbsPer100,
    required this.fatPer100,
    this.fibrePer100,
  });

  final String id;
  final String name;
  final String? nameAr;
  final String? barcode;
  final double kcalPer100;
  final double proteinPer100;
  final double carbsPer100;
  final double fatPer100;
  final double? fibrePer100;

  /// The name to draw: his language when the catalogue has it.
  String label({required bool arabic}) {
    final ar = nameAr?.trim() ?? '';
    if (arabic && ar.isNotEmpty) return ar;
    return name.trim();
  }
}

/// Searching the food catalogue over the FIT CLUB API.
///
/// This is the real catalogue (USDA FoodData Central loaded into `api.foods`),
/// not a copy in the app: the search is the server's, so the numbers the client
/// logs are the numbers the club holds.
class ApiFoodSearch {
  const ApiFoodSearch(this._api);

  final ApiClient _api;

  static double _num(Object? v) =>
      v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);
  static double? _opt(Object? v) =>
      v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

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
