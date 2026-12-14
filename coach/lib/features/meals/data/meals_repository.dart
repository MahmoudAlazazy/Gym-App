import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/write_result.dart';

import '../domain/coach_meal.dart';

/// The coach's own meal library, the shared food catalogue behind it, and the
/// bucket his meal photos live in.
abstract class MealsRepository {
  Future<List<CoachMeal>> loadMeals({String query = ''});

  Future<List<CatalogueFood>> searchCatalogue(String query);

  /// Creates or updates a meal and returns its id.
  Future<String> saveMeal(CoachMealDraft draft);

  Future<void> deleteMeal(String id);

  Future<String> uploadPhoto({required Uint8List bytes, required String extension});

  Future<String?> photoUrl(String path);
}

class SupabaseMealsRepository implements MealsRepository {
  SupabaseMealsRepository(this._db);

  final SupabaseClient _db;

  /// Private bucket, one folder per coach. The policies are in
  /// supabase/27-coach-meal-photos.sql.
  static const String bucket = 'coach-meals';

  String get _coachId {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async {
    var request = _db
        .from('coach_meals')
        .select('id, name_en, name_ar, kcal, protein_g, carbs_g, fat_g, photo_path, '
            'barcode, source_fdc_id, created_at')
        .eq('coach_id', _coachId);
    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      // The Arabic name may be null; a null in an `or` filter simply does not
      // match, which is what we want.
      request = request.or('name_en.ilike.%$trimmed%,name_ar.ilike.%$trimmed%');
    }
    final rows = await request.order('created_at', ascending: false).limit(200);
    return [
      for (final row in rows)
        CoachMeal(
          id: row['id'] as String,
          nameEn: row['name_en'] as String,
          nameAr: row['name_ar'] as String?,
          kcal: (row['kcal'] as num).toDouble(),
          proteinG: (row['protein_g'] as num?)?.toDouble(),
          carbsG: (row['carbs_g'] as num?)?.toDouble(),
          fatG: (row['fat_g'] as num?)?.toDouble(),
          photoPath: row['photo_path'] as String?,
          barcode: row['barcode'] as String?,
          sourceFdcId: (row['source_fdc_id'] as num?)?.toInt(),
          createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '')?.toLocal(),
        ),
    ];
  }

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async {
    final trimmed = query.trim();
    var request = _db
        .from('food_catalogue')
        .select('fdc_id, name_en, name_ar, kcal, protein_g, carbs_g, fat_g');
    if (trimmed.isNotEmpty) {
      request = request.or('name_en.ilike.%$trimmed%,name_ar.ilike.%$trimmed%');
    }
    final rows = await request.order('name_en').limit(40);
    return [
      for (final row in rows)
        CatalogueFood(
          fdcId: (row['fdc_id'] as num).toInt(),
          nameEn: row['name_en'] as String,
          nameAr: row['name_ar'] as String?,
          kcal: (row['kcal'] as num).toDouble(),
          proteinG: (row['protein_g'] as num?)?.toDouble(),
          carbsG: (row['carbs_g'] as num?)?.toDouble(),
          fatG: (row['fat_g'] as num?)?.toDouble(),
        ),
    ];
  }

  @override
  Future<String> saveMeal(CoachMealDraft draft) async {
    final payload = {
      'coach_id': _coachId,
      'name_en': draft.nameEn,
      'name_ar': (draft.nameAr?.trim().isEmpty ?? true) ? null : draft.nameAr!.trim(),
      'kcal': draft.kcal,
      'protein_g': draft.proteinG,
      'carbs_g': draft.carbsG,
      'fat_g': draft.fatG,
      'photo_path': draft.photoPath,
      'barcode': draft.barcode,
      'source_fdc_id': draft.sourceFdcId,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (draft.id == null) {
      final row = await _db.from('coach_meals').insert(payload).select('id').single();
      return row['id'] as String;
    }
    await requireWritten(
      _db.from('coach_meals').update(payload).eq('id', draft.id!).select('id'),
      'the meal',
    );
    return draft.id!;
  }

  @override
  Future<void> deleteMeal(String id) async {
    await requireWritten(
      _db.from('coach_meals').delete().eq('id', id).eq('coach_id', _coachId).select('id'),
      'the meal',
    );
  }

  @override
  Future<String> uploadPhoto({required Uint8List bytes, required String extension}) async {
    final path = '$_coachId/${DateTime.now().millisecondsSinceEpoch}.$extension';
    await _db.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: _mime(extension), upsert: true),
        );
    return path;
  }

  @override
  Future<String?> photoUrl(String path) async {
    if (path.isEmpty) return null;
    try {
      return await _db.storage.from(bucket).createSignedUrl(path, 3600);
    } on StorageException {
      return null;
    }
  }

  static String _mime(String extension) => switch (extension.toLowerCase()) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
}
