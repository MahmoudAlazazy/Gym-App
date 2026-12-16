import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/exercise_attribution.dart';

/// The distinct sources behind the catalogue.
///
/// `source` is the group, so one row per source is returned rather than one per
/// exercise; the licence and the notice are taken from the first row that has
/// them. Only the three attribution columns are selected.
class AttributionRemoteDataSource {
  const AttributionRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<List<ExerciseAttribution>> attributions() async {
    final List<Map<String, dynamic>> rows = await _client
        .from('exercise_catalogue')
        .select('source, source_license, source_attribution')
        .not('source', 'is', null);

    final bySource = <String, ExerciseAttribution>{};
    for (final row in rows) {
      final source = (row['source'] as String?)?.trim();
      if (source == null || source.isEmpty) continue;
      final licence = (row['source_license'] as String?)?.trim();
      final notice = (row['source_attribution'] as String?)?.trim();
      final existing = bySource[source];
      bySource[source] = ExerciseAttribution(
        source: source,
        licence: licence == null || licence.isEmpty
            ? (existing?.licence ?? 'licence not recorded')
            : licence,
        notice: notice == null || notice.isEmpty ? existing?.notice : notice,
      );
    }
    final list = bySource.values.toList()
      ..sort(
          (a, b) => a.source.toLowerCase().compareTo(b.source.toLowerCase()));
    return list;
  }
}
