import '../../../../core/network/api_client.dart';
import '../../domain/entities/meal_entry.dart';
import '../../../targets/domain/entities/nutrition_target.dart';
import '../../../../core/network/mime_type.dart';
import 'meal_data_source.dart';

/// The client's food log through the FIT CLUB API.
///
/// Two shapes of the old local schema are not in the API and are handled here
/// rather than invented: there is no separate meal-photo table, so a photo is
/// uploaded and stored on the entry it belongs to; and a row logged before the
/// portion fields existed has no amount or unit, so the portion falls back to
/// the grams it does have.
class ApiMealDataSource implements MealDataSource {
  const ApiMealDataSource(this._api);

  final ApiClient _api;

  double _num(Object? v, [double fallback = 0]) => v is num
      ? v.toDouble()
      : (v is String ? double.tryParse(v) ?? fallback : fallback);

  String _day(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  DateTime _date(Object? raw) {
    final text = raw as String? ?? '';
    final parsed =
        text.length >= 10 ? DateTime.tryParse(text.substring(0, 10)) : null;
    final date = parsed ?? DateTime.now();
    return DateTime(date.year, date.month, date.day);
  }

  MealEntry _entry(Map<String, dynamic> row) {
    final grams = row['grams'] == null ? null : _num(row['grams']);
    return MealEntry(
      id: row['id'] as String,
      eatenOn: _date(row['eaten_on']),
      slot: MealSlot.fromWire(row['meal_slot'] as String? ?? 'lunch'),
      name: row['name'] as String? ?? '',
      amount: row['amount'] == null ? (grams ?? 0) : _num(row['amount']),
      unit: row['unit'] as String? ?? 'g',
      energyKcal: _num(row['energy_kcal']),
      proteinG: _num(row['protein_g']),
      carbG: _num(row['carb_g']),
      fatG: _num(row['fat_g']),
      fibreG: row['fibre_g'] == null ? null : _num(row['fibre_g']),
      foodId: row['food_id'] as String?,
      photoId: row['photo_url'] as String?,
      brand: row['brand'] as String?,
      grams: grams,
      isEstimate: row['is_estimate'] as bool? ?? false,
      note: row['note'] as String?,
    );
  }

  List<Map<String, dynamic>> _items(Object? data) =>
      data is Map<String, dynamic>
          ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .toList()
          : const <Map<String, dynamic>>[];

  @override
  Future<List<MealEntry>> entriesForDay(DateTime day,
      {String? clientId}) async {
    final data =
        await _api.get('/api/v1/client/meals', query: {'date': _day(day)});
    final entries = [for (final row in _items(data)) _entry(row)];
    entries.sort((a, b) => a.slot.index.compareTo(b.slot.index));
    return entries;
  }

  @override
  Future<MealEntry> logEntry(MealEntry entry) async {
    final data = await _api.post('/api/v1/client/meals', body: {
      'name': entry.name,
      'meal_slot': entry.slot.wire,
      'eaten_on': _day(entry.eatenOn),
      if (entry.foodId != null) 'food_id': entry.foodId,
      if (entry.brand != null) 'brand': entry.brand,
      'amount': entry.amount,
      'unit': entry.unit,
      if (entry.grams != null) 'grams': entry.grams,
      'energy_kcal': entry.energyKcal,
      'protein_g': entry.proteinG,
      'carb_g': entry.carbG,
      'fat_g': entry.fatG,
      if (entry.fibreG != null) 'fibre_g': entry.fibreG,
      'is_estimate': entry.isEstimate,
      if (entry.note != null) 'note': entry.note,
    });
    final row = data is Map<String, dynamic> ? data['entry'] : null;
    if (row is! Map<String, dynamic>)
      throw StateError('the server saved the meal but returned no row');
    return _entry(row);
  }

  @override
  Future<void> deleteEntry(String id) async {
    await _api.delete('/api/v1/client/meals/$id');
  }

  Future<String> _upload(List<int> bytes, String extension) async {
    final data = await _api.uploadFile('/api/v1/uploads',
        bytes: bytes,
        filename: 'meal.$extension',
        contentType: mimeForExtension(extension));
    final url = data is Map<String, dynamic> ? data['url'] as String? : null;
    if (url == null) throw StateError('the upload returned no URL');
    return url;
  }

  /// The API keeps a meal photo on the entry itself, so this writes the entry
  /// that carries the photo and returns its id.
  @override
  Future<String> attachPhoto({
    required DateTime day,
    required MealSlot slot,
    required List<int> bytes,
    required String extension,
    String? caption,
  }) async {
    final url = await _upload(bytes, extension);
    final data = await _api.post('/api/v1/client/meals', body: {
      'name': caption == null || caption.trim().isEmpty
          ? 'Meal photo'
          : caption.trim(),
      'meal_slot': slot.wire,
      'eaten_on': _day(day),
      'photo_url': url,
      if (caption != null && caption.trim().isNotEmpty) 'note': caption.trim(),
    });
    final row = data is Map<String, dynamic> ? data['entry'] : null;
    final id = row is Map<String, dynamic> ? row['id'] as String? : null;
    if (id == null)
      throw StateError('the server saved the photo but returned no row');
    return id;
  }

  @override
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
    String? url;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      url = await _upload(photoBytes, 'jpg');
    }
    final data = await _api.post('/api/v1/client/meals', body: {
      'name':
          note == null || note.trim().isEmpty
              ? (defaultName ?? note?.trim() ?? '')
              : note.trim(),
      'meal_slot': slot.wire,
      'eaten_on': _day(day ?? DateTime.now()),
      'energy_kcal': calories,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      if (url != null) 'photo_url': url,
      if (libraryMealId != null) 'meal_id': libraryMealId,
    });
    final row = data is Map<String, dynamic> ? data['entry'] : null;
    final id = row is Map<String, dynamic> ? row['id'] as String? : null;
    if (id == null)
      throw StateError('the server saved the check-in but returned no row');
    return id;
  }

  @override
  Future<NutritionTarget?> currentTarget({String? clientId}) async {
    final data = await _api.get('/api/v1/client/targets');
    if (data is! Map<String, dynamic>) return null;
    final approved = data['approved'];
    if (approved is! Map<String, dynamic>) return null;
    // The same entity the targets screen reads: one class for one row of
    // api.nutrition_targets, so the meal day and the targets page can never
    // disagree about what the coach set.
    return NutritionTarget(
      id: approved['id'] as String? ?? '',
      energyKcal: _num(approved['energy_kcal']).round(),
      proteinG: _num(approved['protein_g']).round(),
      carbG: _num(approved['carb_g']).round(),
      fatG: _num(approved['fat_g']).round(),
      source: approved['source'] as String? ?? 'coach',
      approvedAt: _date(approved['approved_at'] ?? approved['effective_from']),
      effectiveFrom: _date(approved['effective_from']),
      setByName: approved['set_by_name'] as String?,
    );
  }
}
