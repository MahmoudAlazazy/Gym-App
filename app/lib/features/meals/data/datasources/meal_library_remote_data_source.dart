import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/catalogue_food.dart';
import '../../domain/entities/coach_meal.dart';
import '../../domain/repositories/meal_library_repository.dart';

/// Talks to `food_catalogue` and `coach_meals`, and to Open Food Facts for the
/// one barcode a coach looks up.
class MealLibraryRemoteDataSource {
  const MealLibraryRemoteDataSource(this._client, {http.Client? httpClient})
      : _http = httpClient;

  final SupabaseClient _client;
  final http.Client? _http;

  /// Open Food Facts asks for a client that identifies itself, and the header
  /// says what the lookups are for.
  static const _userAgent =
      'GymApp/1.0 (Flutter; meal library barcode lookup; contact: support@gymapp.example)';

  static const _catalogueColumns =
      'fdc_id, name_en, name_ar, kcal, protein_g, carbs_g, fat_g';
  static const _mealColumns =
      'id, coach_id, name_en, name_ar, kcal, protein_g, carbs_g, fat_g, photo_path, barcode, source_fdc_id';

  Future<List<CatalogueFood>> searchCatalogue(String query,
      {int limit = 40}) async {
    final trimmed = query.trim();
    var request = _client.from('food_catalogue').select(_catalogueColumns);
    if (trimmed.isNotEmpty) {
      request = request.or('name_en.ilike.%$trimmed%,name_ar.ilike.%$trimmed%');
    }
    final rows = await request.order('name_en').limit(limit);
    return rows.map(_mapFood).toList();
  }

  Future<List<CoachMeal>> library(String coachId) async {
    final rows = await _client
        .from('coach_meals')
        .select(_mealColumns)
        .eq('coach_id', coachId)
        .order('created_at', ascending: false);
    return rows.map(_mapMeal).toList();
  }

  Future<CoachMeal> create(CoachMeal meal) async {
    final row = await _client
        .from('coach_meals')
        .insert({
          'coach_id': meal.coachId,
          'name_en': meal.nameEn,
          'name_ar': meal.nameAr,
          'kcal': meal.kcal,
          'protein_g': meal.proteinG,
          'carbs_g': meal.carbsG,
          'fat_g': meal.fatG,
          'photo_path': meal.photoPath,
          'barcode': meal.barcode,
          'source_fdc_id': meal.sourceFdcId,
        })
        .select(_mealColumns)
        .single();
    return _mapMeal(row);
  }

  Future<CoachMeal> update(CoachMeal meal) async {
    final row = await _client
        .from('coach_meals')
        .update({
          'name_en': meal.nameEn,
          'name_ar': meal.nameAr,
          'kcal': meal.kcal,
          'protein_g': meal.proteinG,
          'carbs_g': meal.carbsG,
          'fat_g': meal.fatG,
          'photo_path': meal.photoPath,
        })
        .eq('id', meal.id)
        .select(_mealColumns)
        .single();
    return _mapMeal(row);
  }

  Future<void> delete(String id) async {
    await _client.from('coach_meals').delete().eq('id', id);
  }

  /// A live lookup. Nothing is written here: the coach decides what to save.
  Future<BarcodeProduct?> lookupBarcode(String barcode) async {
    final client = _http ?? http.Client();
    final uri =
        Uri.parse('https://world.openfoodfacts.org/api/v2/product/$barcode.json'
            '?fields=product_name,brands,nutriments');
    final response = await client.get(uri, headers: {'User-Agent': _userAgent});
    if (response.statusCode == 429) {
      throw const BarcodeLookupError('rateLimited');
    }
    if (response.statusCode != 200) {
      throw const BarcodeLookupError('unavailable');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body['status'] == 0 || body['product'] == null) return null;
    final product = body['product'] as Map<String, dynamic>;
    final nutriments =
        (product['nutriments'] as Map?)?.cast<String, dynamic>() ?? {};
    double? per100(String key) {
      final value = nutriments[key];
      return value is num ? value.toDouble() : null;
    }

    final name = (product['product_name'] as String?)?.trim();
    if (name == null || name.isEmpty) return null;
    return BarcodeProduct(
      barcode: barcode,
      name: name,
      brand: (product['brands'] as String?)?.split(',').first.trim(),
      kcal: per100('energy-kcal_100g'),
      proteinG: per100('proteins_100g'),
      carbsG: per100('carbohydrates_100g'),
      fatG: per100('fat_100g'),
    );
  }

  CatalogueFood _mapFood(Map<String, dynamic> row) => CatalogueFood(
        fdcId: (row['fdc_id'] as num).toInt(),
        nameEn: row['name_en'] as String,
        nameAr: row['name_ar'] as String?,
        kcal: (row['kcal'] as num).toDouble(),
        proteinG: (row['protein_g'] as num?)?.toDouble(),
        carbsG: (row['carbs_g'] as num?)?.toDouble(),
        fatG: (row['fat_g'] as num?)?.toDouble(),
      );

  CoachMeal _mapMeal(Map<String, dynamic> row) => CoachMeal(
        id: row['id'] as String,
        coachId: row['coach_id'] as String,
        nameEn: row['name_en'] as String,
        nameAr: row['name_ar'] as String?,
        kcal: (row['kcal'] as num).toDouble(),
        proteinG: (row['protein_g'] as num?)?.toDouble(),
        carbsG: (row['carbs_g'] as num?)?.toDouble(),
        fatG: (row['fat_g'] as num?)?.toDouble(),
        photoPath: row['photo_path'] as String?,
        barcode: row['barcode'] as String?,
        sourceFdcId: (row['source_fdc_id'] as num?)?.toInt(),
      );
}

/// A barcode lookup that did not produce a product, with a reason the screen
/// can show rather than a silent empty result.
class BarcodeLookupError implements Exception {
  const BarcodeLookupError(this.reason);

  final String reason;
}
