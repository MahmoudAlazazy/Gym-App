import '../../../../core/network/api_client.dart';
import '../../../../core/network/json_number.dart';
import '../../../onboarding/domain/entities/goal_profile.dart';
import '../../domain/entities/nutrition_target.dart';
import '../../domain/entities/targets_view.dart';
import '../../domain/entities/target_suggestion.dart';
import 'targets_data_source.dart';

/// Nutrition targets through the FIT CLUB API.
///
/// Two facts, kept apart on purpose: the approved target is what the client is
/// on, and a suggestion is only a suggestion until a coach approves it. The API
/// stores the inputs the suggestion was worked out from next to it, so the coach
/// can judge the numbers rather than trust them.
class ApiTargetsDataSource implements TargetsDataSource {
  const ApiTargetsDataSource(this._api);

  final ApiClient _api;

  DateTime _date(Object? raw) {
    final text = raw as String? ?? '';
    final parsed =
        text.length >= 10 ? DateTime.tryParse(text.substring(0, 10)) : null;
    final date = parsed ?? DateTime.now();
    return DateTime(date.year, date.month, date.day);
  }

  NutritionTarget _target(Map<String, dynamic> row, {required bool approved}) =>
      NutritionTarget(
        id: row['id'] as String,
        energyKcal: (jsonDouble(row['energy_kcal']) ?? 0).round(),
        proteinG: (jsonDouble(row['protein_g']) ?? 0).round(),
        carbG: (jsonDouble(row['carb_g']) ?? 0).round(),
        fatG: (jsonDouble(row['fat_g']) ?? 0).round(),
        source: row['source'] as String? ?? (approved ? 'coach' : 'suggested'),
        approvedAt: approved
            ? _date(row['approved_at'] ?? row['effective_from'])
            : null,
        effectiveFrom: _date(row['effective_from']),
        setByName: row['set_by_name'] as String?,
      );

  /// The server's own suggestion, with the inputs it was worked out from.
  ///
  /// The read returns the pending row as `waiting_for_coach`; the name is the
  /// coach's side of it, the numbers are the client's. The app used to ignore
  /// this row and recompute the same thing locally with a different formula,
  /// which is how one client ended up with two calorie targets.
  TargetSuggestion? _suggestion(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final kcal = jsonDouble(raw['energy_kcal']);
    if (kcal == null) return null;
    final inputs = raw['inputs'];
    final map =
        inputs is Map<String, dynamic> ? inputs : const <String, dynamic>{};
    final weight = jsonDouble(map['weight_kg']);
    return TargetSuggestion(
      energyKcal: kcal.round(),
      proteinG: (jsonDouble(raw['protein_g']) ?? 0).round(),
      carbG: (jsonDouble(raw['carb_g']) ?? 0).round(),
      fatG: (jsonDouble(raw['fat_g']) ?? 0).round(),
      inputs: TargetInputs(
        weightKg: weight ?? 0,
        goal: FitnessGoal.parse(map['goal'] as String?),
        daysPerWeek: jsonDouble(map['days_per_week'])?.round(),
        heightCm: jsonDouble(map['height_cm']),
        age: jsonDouble(map['age'])?.round(),
        usedFallbackWeight: map['used_fallback_weight'] == true,
      ),
    );
  }

  @override
  Future<TargetsView> current(String clientId) async {
    final data = await _api.get('/api/v1/client/targets');
    if (data is! Map<String, dynamic>) return TargetsView.empty;
    final approved = data['approved'];
    return TargetsView(
      hasCoach: data['has_coach'] == true,
      coachName: data['coach_name'] as String?,
      target: approved is Map<String, dynamic>
          ? _target(approved, approved: true)
          : null,
      suggested: _suggestion(data['waiting_for_coach']),
      waitingForCoach:
          data['has_coach'] == true && approved is! Map<String, dynamic>,
    );
  }

  @override
  Future<NutritionTarget> suggest(
      String clientId, TargetSuggestion suggestion) async {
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
    if (row is! Map<String, dynamic>)
      throw StateError('the server saved the suggestion but returned no row');
    return _target(row, approved: false);
  }

  @override
  Future<NutritionTarget> accept({
    required int energyKcal,
    required int proteinG,
    required int carbG,
    required int fatG,
  }) async {
    final data = await _api.post('/api/v1/client/targets/accept', body: {
      'energy_kcal': energyKcal,
      'protein_g': proteinG,
      'carb_g': carbG,
      'fat_g': fatG,
    });
    final row = data is Map<String, dynamic> ? data['target'] : null;
    if (row is! Map<String, dynamic>) {
      throw StateError('The server saved the target but returned no row');
    }
    return _target(row, approved: true);
  }
}
