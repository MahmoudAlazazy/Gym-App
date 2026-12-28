import 'dart:typed_data';

import '../../../core/network/api_client.dart';
import '../../../core/network/mime_type.dart';
import '../domain/coach_meal.dart';
import 'meals_repository.dart';
import '../../../core/utils/json_value.dart';

/// The coach's meal library and the food catalogue behind it, through the API.
///
/// Two limits of the API are kept visible instead of papered over: a meal has no
/// barcode or catalogue id column there, so those two fields come back empty and
/// are not sent; and catalogue foods are keyed by uuid, so [CatalogueFood.fdcId]
/// is a stable number derived from that id, used only to tell rows apart.
class ApiMealsRepository implements MealsRepository, PagedMealsRepository {
  ApiMealsRepository(this._api);

  final ApiClient _api;

  double? _num(Object? v) =>
      v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

  List<Map<String, dynamic>> _items(Object? data) =>
      data is Map<String, dynamic>
          ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .toList()
          : const <Map<String, dynamic>>[];

  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async {
    final q = query.trim();
    final data = await _api
        .get('/api/v1/coach/meals', query: {if (q.isNotEmpty) 'q': q});
    return [for (final row in _items(data)) _meal(row)];
  }

  CoachMeal _meal(Map<String, dynamic> row) => CoachMeal(
        id: row['id'] as String,
        nameEn: row['name'] as String? ?? '',
        nameAr: row['name_ar'] as String?,
        kcal: _num(row['kcal']) ?? 0,
        proteinG: _num(row['protein_g']),
        carbsG: _num(row['carbs_g']),
        fatG: _num(row['fat_g']),
        photoPath: row['photo_url'] as String?,
        barcode: row['barcode'] as String?,
        sourceFdcId: (row['source_fdc_id'] as num?)?.toInt(),
        createdAt: JsonValue.date(row['created_at']),
      );

  @override
  Future<MealsPage> loadMealsPage({
    String query = '',
    int page = 1,
    int limit = 50,
  }) async {
    final q = query.trim();
    final data = await _api.get('/api/v1/coach/meals', query: {
      if (q.isNotEmpty) 'q': q,
      'page': page,
      'limit': limit,
    });
    return MealsPage(
      items: [for (final row in _items(data)) _meal(row)],
      hasMore: data is Map<String, dynamic> && data['has_more'] == true,
      total: data is Map<String, dynamic>
          ? (data['total'] as num?)?.toInt()
          : null,
    );
  }

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async {
    final q = query.trim();
    final data = await _api.get('/api/v1/catalogue/foods',
        query: {if (q.isNotEmpty) 'q': q, 'limit': 40});
    return [
      for (final row in _items(data))
        CatalogueFood(
          fdcId: (row['id'] as String? ?? '').hashCode & 0x7fffffff,
          nameEn: row['name'] as String? ?? '',
          nameAr: row['name_ar'] as String?,
          kcal: _num(row['kcal']) ?? 0,
          proteinG: _num(row['protein_g']),
          carbsG: _num(row['carbs_g']),
          fatG: _num(row['fat_g']),
        ),
    ];
  }

  @override
  Future<String> saveMeal(CoachMealDraft draft) async {
    final ar = draft.nameAr?.trim();
    final body = <String, Object?>{
      'name': draft.nameEn,
      if (ar != null && ar.isNotEmpty) 'name_ar': ar,
      'kcal': draft.kcal,
      if (draft.proteinG != null) 'protein_g': draft.proteinG,
      if (draft.carbsG != null) 'carbs_g': draft.carbsG,
      if (draft.fatG != null) 'fat_g': draft.fatG,
      if (draft.photoPath != null) 'photo_url': draft.photoPath,
    };
    final id = draft.id;
    final data = id == null
        ? await _api.post('/api/v1/coach/meals', body: body)
        : await _api.patch('/api/v1/coach/meals/$id', body: body);
    final meal = data is Map<String, dynamic> ? data['meal'] : null;
    final saved = meal is Map<String, dynamic> ? meal['id'] as String? : id;
    if (saved == null)
      throw StateError('the server saved the meal but returned no id');
    return saved;
  }

  @override
  Future<void> deleteMeal(String id) async {
    await _api.delete('/api/v1/coach/meals/$id');
  }

  @override
  Future<String> uploadPhoto(
      {required Uint8List bytes, required String extension}) async {
    final data = await _api.uploadFile('/api/v1/uploads',
        bytes: bytes,
        filename: 'meal.$extension',
        contentType: mimeForExtension(extension));
    final url = data is Map<String, dynamic> ? data['url'] as String? : null;
    if (url == null) throw StateError('the upload returned no URL');
    return url;
  }

  /// Uploads come back as full URLs, so the stored value already is the link.
  @override
  Future<String?> photoUrl(String path) async => path.isEmpty ? null : path;
}
