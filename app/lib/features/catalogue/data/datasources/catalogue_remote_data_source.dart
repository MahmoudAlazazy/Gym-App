import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/catalogue_exercise.dart';
import '../../../credits/domain/entities/exercise_attribution.dart';
import 'catalogue_data_source.dart';

/// Reads `public.exercise_catalogue`. The table is readable by any signed-in
/// user and writable by nobody from the app, so there is no write path here.
class CatalogueRemoteDataSource implements CatalogueDataSource {
  const CatalogueRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const _columns =
      'id, name, body_part, equipment, target_muscle, secondary_muscles, '
      'category, instructions';

  @override
  Future<List<CatalogueExercise>> browse({
    String query = '',
    String? bodyPart,
    String? equipment,
    int limit = 50,
  }) async {
    var request = _client.from('exercise_catalogue').select(_columns);
    if (query.trim().isNotEmpty) {
      // Search runs on the raw lowercase name; the UI title-cases for display.
      request = request.ilike('name', '%${query.trim().toLowerCase()}%');
    }
    if (bodyPart != null && bodyPart.isNotEmpty) {
      request = request.eq('body_part', bodyPart);
    }
    if (equipment != null && equipment.isNotEmpty) {
      request = request.eq('equipment', equipment);
    }
    final rows = await request.order('name').limit(limit);
    return rows.map(_map).toList();
  }

  @override
  Future<CatalogueExercise?> byId(String id) async {
    final rows = await _client
        .from('exercise_catalogue')
        .select(_columns)
        .eq('id', id)
        .limit(1);
    if (rows.isEmpty) return null;
    return _map(rows.first);
  }

  CatalogueExercise _map(Map<String, dynamic> row) {
    return CatalogueExercise(
      id: row['id'] as String,
      name: row['name'] as String,
      bodyPart: row['body_part'] as String,
      equipment: row['equipment'] as String,
      targetMuscle: row['target_muscle'] as String?,
      secondaryMuscles:
          (row['secondary_muscles'] as List?)?.cast<String>() ?? const [],
      instructions: (row['instructions'] as List?)?.cast<String>() ?? const [],
      category: row['category'] as String?,
    );
  }

  @override
  Future<List<ExerciseAttribution>> attributions() async {
    final rows = await _client
        .from('exercise_catalogue')
        .select('source, source_license, source_attribution')
        .limit(5000);
    final bySource = <String, ExerciseAttribution>{};
    for (final row in rows) {
      final source = '${row['source'] ?? ''}'.trim();
      if (source.isEmpty) continue;
      final notice = (row['source_attribution'] as String?)?.trim();
      bySource[source] = ExerciseAttribution(
        source: source,
        licence: '${row['source_license'] ?? ''}'.trim(),
        notice: notice == null || notice.isEmpty ? null : notice,
      );
    }
    return bySource.values.toList();
  }
}
