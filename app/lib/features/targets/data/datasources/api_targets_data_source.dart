import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json_number.dart';
import '../../domain/entities/nutrition_target.dart';
import '../../domain/entities/target_suggestion.dart';
import 'targets_remote_data_source.dart';

/// Nutrition targets through the FIT CLUB API.
///
/// Two facts, kept apart on purpose: the approved target is what the client is
/// on, and a suggestion is only a suggestion until a coach approves it. The API
/// stores the inputs the suggestion was worked out from next to it, so the coach
/// can judge the numbers rather than trust them.
class ApiTargetsDataSource implements TargetsRemoteDataSource {
  const ApiTargetsDataSource(this._api);

  final ApiClient _api;

  DateTime _date(Object? raw) {
    final text = raw as String? ?? '';
    final parsed = text.length >= 10 ? DateTime.tryParse(text.substring(0, 10)) : null;
    final date = parsed ?? DateTime.now();
    return DateTime(date.year, date.month, date.day);
  }

  NutritionTarget _target(Map<String, dynamic> row, {required bool approved}) => NutritionTarget(
        id: row['id'] as String,
        energyKcal: (jsonDouble(row['energy_kcal']) ?? 0).round(),
        proteinG: (jsonDouble(row['protein_g']) ?? 0).round(),
        carbG: (jsonDouble(row['carb_g']) ?? 0).round(),
        fatG: (jsonDouble(row['fat_g']) ?? 0).round(),
        source: row['source'] as String? ?? (approved ? 'coach' : 'suggested'),
        approvedAt: approved ? _date(row['approved_at'] ?? row['effective_from']) : null,
        effectiveFrom: _date(row['effective_from']),
      );

  @override
  Future<NutritionTarget?> current(String clientId) async {
    final data = await _api.get('/api/v1/client/targets');
    if (data is! Map<String, dynamic>) return null;
    final approved = data['approved'];
    if (approved is! Map<String, dynamic>) return null;
    return _target(approved, approved: true);
  }

  @override
  Future<NutritionTarget> suggest(String clientId, TargetSuggestion suggestion) async {
    final inputs = suggestion.inputs;
    final data = await _api.post('/api/v1/client/targets', body: {
      'energy_kcal': suggestion.energyKcal,
      'protein_g': suggestion.proteinG,
      'carb_g': suggestion.carbG,
      'fat_g': suggestion.fatG,
      'inputs': {
        if (inputs.weightKg > 0) 'weight_kg': inputs.weightKg,
        if (inputs.goal != null) 'goal': inputs.goal!.dbValue,
        if (inputs.daysPerWeek != null) 'days_per_week': inputs.daysPerWeek,
        if (inputs.heightCm != null) 'height_cm': inputs.heightCm,
        if (inputs.age != null) 'age': inputs.age,
        'used_fallback_weight': inputs.usedFallbackWeight,
      },
    });
    final row = data is Map<String, dynamic> ? data['target'] : null;
    if (row is! Map<String, dynamic>) throw StateError('the server saved the suggestion but returned no row');
    return _target(row, approved: false);
  }

  @override
  Future<NutritionTarget> approve({
    required String id,
    required int energyKcal,
    required int proteinG,
    required int carbG,
    required int fatG,
  }) async {
    // Approval is a coach decision and lives in the coach app, which has its own
    // repository for it. The client app must not be able to approve its own
    // numbers, so this refuses rather than quietly writing an approved row.
    throw const AppException(
      'Approving a target is the coach\'s call, and happens in the coach app.',
      code: 'coach_only',
    );
  }
}
