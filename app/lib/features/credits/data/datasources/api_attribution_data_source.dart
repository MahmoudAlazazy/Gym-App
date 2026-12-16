import '../../../../core/network/api_client.dart';
import '../../domain/entities/exercise_attribution.dart';
import '../../domain/repositories/attribution_repository.dart';

/// The licences the catalogue is published under, through the FIT CLUB API.
///
/// One row per source: the API groups them, so the screen lists three sources
/// rather than six and a half thousand exercises.
class ApiAttributionDataSource implements AttributionRepository {
  const ApiAttributionDataSource(this._api);

  final ApiClient _api;

  @override
  Future<List<ExerciseAttribution>> attributions() async {
    final data = await _api.get('/api/v1/catalogue/terms');
    final items = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
        : const <dynamic>[];
    return [
      for (final row in items.whereType<Map<String, dynamic>>())
        ExerciseAttribution(
          source: '${row['source'] ?? ''}'.trim(),
          licence: '${row['source_license'] ?? ''}'.trim(),
          notice: (row['attribution'] as String?)?.trim().isEmpty ?? true
              ? null
              : (row['attribution'] as String).trim(),
        ),
    ];
  }
}
