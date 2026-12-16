import '../../../core/network/api_client.dart';
import '../domain/nutrition_plan.dart';

/// The plan the coach sent, and the client's own tick on each meal.
///
/// Both calls are the client's own rows on the API: the plan is read, and eating
/// a meal is one row per meal per day, so a second tap is the same fact and not a
/// duplicate.
class ApiNutritionRepository {
  ApiNutritionRepository(this._api);

  final ApiClient _api;

  double _num(Object? v) =>
      v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);
  double? _opt(Object? v) =>
      v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

  /// The newest plan the coach sent, or null when he has not sent one.
  Future<NutritionPlan?> plan() async {
    final data = await _api.get('/api/v1/client/nutrition-plan');
    if (data is! Map<String, dynamic>) return null;
    final plan = data['plan'] as Map<String, dynamic>?;
    if (plan == null) return null;
    final meals = <PlanMeal>[];
    for (final raw in (data['meals'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()) {
      final totals =
          raw['totals'] as Map<String, dynamic>? ?? const <String, dynamic>{};
      meals.add(PlanMeal(
        id: raw['id'] as String,
        name: raw['name'] as String? ?? '',
        note: raw['note'] as String? ?? '',
        eatenToday: raw['eaten_today'] as bool? ?? false,
        kcal: _num(totals['kcal']),
        protein: _num(totals['protein_g']),
        carbs: _num(totals['carbs_g']),
        fat: _num(totals['fat_g']),
        foods: [
          for (final item
              in (raw['items'] as List<dynamic>? ?? const <dynamic>[])
                  .whereType<Map<String, dynamic>>())
            PlanFood(
              foodId: item['food_id'] as String?,
              name: item['name'] as String? ?? '',
              nameAr: item['name_ar'] as String?,
              amountG: _num(item['amount_g']),
              kcal: _opt(item['kcal']),
              protein: _opt(item['protein_g']),
              carbs: _opt(item['carbs_g']),
              fat: _opt(item['fat_g']),
            ),
        ],
      ));
    }
    final totals =
        data['totals'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    return NutritionPlan(
      id: plan['id'] as String,
      title: plan['title'] as String? ?? '',
      note: plan['note'] as String? ?? '',
      coachName: plan['coach_name'] as String?,
      meals: meals,
      kcal: _num(totals['kcal']),
      protein: _num(totals['protein_g']),
      carbs: _num(totals['carbs_g']),
      fat: _num(totals['fat_g']),
    );
  }

  /// Marks a meal eaten today, or takes the tick back.
  Future<void> setEaten(String mealId, {required bool eaten}) async {
    if (eaten) {
      await _api.post('/api/v1/client/nutrition-plan/meals/$mealId/eaten');
    } else {
      await _api.delete('/api/v1/client/nutrition-plan/meals/$mealId/eaten');
    }
  }
}
