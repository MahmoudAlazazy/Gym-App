import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/exercise.dart';

/// Reads `public.exercise_catalogue` (created by 09, seeded by 10).
class ExerciseRemoteDataSource {
  ExerciseRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const _columns =
      'id, name, body_part, equipment, target_muscle, secondary_muscles, '
      'category, instructions, media_path, source_license';

  Future<List<Exercise>> search({
    String? query,
    String? bodyPart,
    String? equipment,
    int limit = 60,
  }) async {
    var request = _client.from('exercise_catalogue').select(_columns);
    if (query != null && query.trim().isNotEmpty) {
      // Search runs on the raw lowercase value, not the title-cased display name.
      request = request.ilike('name', '%${query.trim()}%');
    }
    if (bodyPart != null) request = request.eq('body_part', bodyPart);
    if (equipment != null) request = request.eq('equipment', equipment);
    final rows = await request.order('name').limit(limit);
    return rows.map(_toEntity).toList();
  }

  Future<Exercise> byId(String id) async {
    final row = await _client
        .from('exercise_catalogue')
        .select(_columns)
        .eq('id', id)
        .single();
    return _toEntity(row);
  }

  Future<({List<String> bodyParts, List<String> equipment})> filters() async {
    final rows =
        await _client.from('exercise_catalogue').select('body_part, equipment');
    final parts = <String>{};
    final kit = <String>{};
    for (final r in rows) {
      final p = r['body_part'] as String?;
      final e = r['equipment'] as String?;
      if (p != null) parts.add(p);
      if (e != null) kit.add(e);
    }
    return (
      bodyParts: parts.toList()..sort(),
      equipment: kit.toList()..sort(),
    );
  }

  Exercise _toEntity(dynamic row) {
    final map = row as Map<String, dynamic>;
    return Exercise(
      id: map['id'] as String,
      name: map['name'] as String,
      bodyPart: map['body_part'] as String,
      equipment: map['equipment'] as String,
      targetMuscle: map['target_muscle'] as String? ?? '',
      secondaryMuscles:
          (map['secondary_muscles'] as List?)?.cast<String>() ?? const [],
      category: map['category'] as String? ?? 'strength',
      instructions: (map['instructions'] as List?)?.cast<String>() ?? const [],
      mediaPath: map['media_path'] as String?,
      sourceLicense: map['source_license'] as String? ?? 'MIT',
    );
  }
}
