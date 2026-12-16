import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/data/write_result.dart';

import '../../domain/entities/meal_entry.dart';
import '../../domain/entities/nutrition_target.dart';

/// Talks to `meal_entries`, `meal_photos`, the `meals` bucket and the
/// `current_nutrition_target` view. Nothing here computes numbers: an entry
/// arrives with the numbers it was logged with and is written as-is.
class MealRemoteDataSource {
  const MealRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const _entryColumns =
      'id, eaten_on, meal_slot, position, food_id, photo_id, name, brand, amount, '
      'unit, grams, energy_kcal, protein_g, carb_g, fat_g, fibre_g, is_estimate, note';

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  String _day(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  Future<List<MealEntry>> entriesForDay(DateTime day,
      {String? clientId}) async {
    final who = clientId ?? _userId;
    final rows = await _client
        .from('meal_entries')
        .select(_entryColumns)
        .eq('client_id', who)
        .eq('eaten_on', _day(day))
        .order('meal_slot')
        .order('position');
    return rows.map(_mapEntry).toList();
  }

  Future<MealEntry> logEntry(MealEntry entry) async {
    final row = await _client
        .from('meal_entries')
        .insert({
          'client_id': _userId,
          'eaten_on': _day(entry.eatenOn),
          'meal_slot': entry.slot.wire,
          'food_id': entry.foodId,
          'name': entry.name,
          'brand': entry.brand,
          'amount': entry.amount,
          'unit': entry.unit,
          'grams': entry.grams,
          'energy_kcal': entry.energyKcal,
          'protein_g': entry.proteinG,
          'carb_g': entry.carbG,
          'fat_g': entry.fatG,
          'fibre_g': entry.fibreG,
          'is_estimate': entry.isEstimate,
          'note': entry.note,
          'snapshot': {
            'logged_with': entry.foodId == null ? 'own_numbers' : 'catalogue',
          },
        })
        .select(_entryColumns)
        .single();
    return _mapEntry(row);
  }

  Future<void> deleteEntry(String id) async {
    final rows = await _client
        .from('meal_entries')
        .delete()
        .eq('id', id)
        .eq('client_id', _userId)
        .select('id');
    ensureWritten(rows.cast<Map<String, dynamic>>());
  }

  Future<String> attachPhoto({
    required DateTime day,
    required MealSlot slot,
    required List<int> bytes,
    required String extension,
    String? caption,
  }) async {
    final path = '$_userId/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _client.storage.from('meals').uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    final row = await _client
        .from('meal_photos')
        .insert({
          'client_id': _userId,
          'eaten_on': _day(day),
          'meal_slot': slot.wire,
          'storage_path': path,
          'caption': caption,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  /// Saves what the check-in collected: the photo, the slot, the note, the
  /// calories and the library meal it came from, as one row. The photo is
  /// uploaded first, so a row never points at bytes that were not stored.
  Future<String> saveCheckIn({
    required MealSlot slot,
    required int calories,
    /// What to call the entry when he wrote no note: the app's own words, in
    /// the app's language, never an English literal.
    String? defaultName,
    String? note,
    List<int>? photoBytes,
    String? libraryMealId,
    DateTime? day,
  }) async {
    String? path;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      path = '$_userId/${DateTime.now().microsecondsSinceEpoch}.jpg';
      await _client.storage.from('meals').uploadBinary(
            path,
            Uint8List.fromList(photoBytes),
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
    }
    // The coach is whoever the client is subscribed to right now, so the row
    // reaches the coach's screen without the client choosing him again.
    final subscription = await _client
        .from('subscriptions')
        .select('coach_id')
        .eq('client_id', _userId)
        .eq('status', 'active')
        .limit(1)
        .maybeSingle();
    final row = await _client
        .from('meal_photos')
        .insert({
          'client_id': _userId,
          'coach_id': subscription?['coach_id'],
          'eaten_on': _day(day ?? DateTime.now()),
          'meal_slot': slot.wire,
          'storage_path': path ?? '',
          'caption': note,
          'calories': calories,
          'library_meal_id': libraryMealId,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<NutritionTarget?> currentTarget({String? clientId}) async {
    final who = clientId ?? _userId;
    final rows = await _client
        .from('current_nutrition_target')
        .select(
            'effective_from, energy_kcal, protein_g, carb_g, fat_g, fibre_g')
        .eq('client_id', who)
        .limit(1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return NutritionTarget(
      effectiveFrom: DateTime.parse(row['effective_from'] as String),
      energyKcal: (row['energy_kcal'] as num).toDouble(),
      proteinG: (row['protein_g'] as num).toDouble(),
      carbG: (row['carb_g'] as num).toDouble(),
      fatG: (row['fat_g'] as num).toDouble(),
      fibreG: (row['fibre_g'] as num?)?.toDouble(),
      approvedByCoach: true,
    );
  }

  MealEntry _mapEntry(Map<String, dynamic> row) {
    return MealEntry(
      id: row['id'] as String,
      eatenOn: DateTime.parse(row['eaten_on'] as String),
      slot: MealSlot.fromWire(row['meal_slot'] as String),
      name: row['name'] as String,
      amount: (row['amount'] as num).toDouble(),
      unit: row['unit'] as String,
      energyKcal: (row['energy_kcal'] as num).toDouble(),
      proteinG: (row['protein_g'] as num?)?.toDouble() ?? 0,
      carbG: (row['carb_g'] as num?)?.toDouble() ?? 0,
      fatG: (row['fat_g'] as num?)?.toDouble() ?? 0,
      fibreG: (row['fibre_g'] as num?)?.toDouble(),
      foodId: row['food_id'] as String?,
      photoId: row['photo_id'] as String?,
      brand: row['brand'] as String?,
      grams: (row['grams'] as num?)?.toDouble(),
      isEstimate: (row['is_estimate'] as bool?) ?? false,
      note: row['note'] as String?,
    );
  }
}
