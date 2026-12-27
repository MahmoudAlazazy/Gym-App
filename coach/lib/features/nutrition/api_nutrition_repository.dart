import '../../core/network/api_client.dart';
import 'nutrition_plan.dart';
import 'widgets/food_search_cubit.dart';
import 'presentation/nutrition_plan_cubit.dart';

/// Nutrition plans and the food catalogue behind them, through the API.
///
/// The catalogue call here returns the food's own uuid rather than the derived
/// number the meal library uses, because a plan item points at the catalogue row
/// itself: that is what keeps a food one fact in both apps.
class ApiNutritionRepository
    implements NutritionPlanSource, FoodSearchSource {
  ApiNutritionRepository(this._api);

  final ApiClient _api;

  double? _num(Object? v) => v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

  List<Map<String, dynamic>> _items(Object? data) => data is Map<String, dynamic>
      ? (data['items'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>().toList()
      : const <Map<String, dynamic>>[];

  Future<List<FoodRow>> searchFoods(String query, {int limit = 30}) async {
    final q = query.trim();
    final data = await _api.get('/api/v1/catalogue/foods', query: {if (q.isNotEmpty) 'q': q, 'limit': limit});
    return [
      for (final row in _items(data))
        FoodRow(
          id: row['id'] as String,
          name: row['name'] as String? ?? '',
          nameAr: row['name_ar'] as String?,
          kcal: _num(row['kcal']) ?? 0,
          protein: _num(row['protein_g']),
          carbs: _num(row['carbs_g']),
          fat: _num(row['fat_g']),
        ),
    ];
  }

  /// The newest plan for one client, draft or sent: opening a client's plan is
  /// how the coach edits the one he already made instead of starting again.
  Future<NutritionPlan?> forClient(String clientId) async {
    final data = await _api.get('/api/v1/coach/nutrition-plans', query: {'client_id': clientId});
    final items = _items(data);
    if (items.isEmpty) return null;
    return one(items.first['id'] as String);
  }

  Future<NutritionPlan?> one(String planId) async {
    final data = await _api.get('/api/v1/coach/nutrition-plans/$planId');
    if (data is! Map<String, dynamic>) return null;
    final plan = data['plan'] as Map<String, dynamic>?;
    if (plan == null) return null;
    final meals = (data['meals'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map((meal) => PlanMeal(
              name: meal['name'] as String? ?? '',
              note: meal['note'] as String? ?? '',
              items: [
                for (final item in (meal['items'] as List<dynamic>? ?? const <dynamic>[])
                    .whereType<Map<String, dynamic>>())
                  PlanItem(
                    foodId: item['food_id'] as String?,
                    name: item['name'] as String? ?? '',
                    nameAr: item['name_ar'] as String?,
                    amountG: _num(item['amount_g']) ?? 0,
                    kcal: _num(item['kcal']),
                    protein: _num(item['protein_g']),
                    carbs: _num(item['carbs_g']),
                    fat: _num(item['fat_g']),
                  ),
              ],
            ))
        .toList();
    return NutritionPlan(
      id: plan['id'] as String?,
      title: plan['title'] as String? ?? '',
      note: plan['note'] as String? ?? '',
      status: plan['status'] as String? ?? 'draft',
      meals: meals,
    );
  }

  Future<String> create({required String clientId, required String title}) async {
    final data = await _api.post('/api/v1/coach/nutrition-plans', body: {'client_id': clientId, 'title': title});
    final plan = data is Map<String, dynamic> ? data['plan'] as Map<String, dynamic>? : null;
    final id = plan?['id'] as String?;
    if (id == null) throw StateError('the plan was not created');
    return id;
  }

  /// Saves the whole plan: its meals, the foods in them and the amounts. The
  /// server works out every item's numbers from the catalogue.
  Future<NutritionPlan> save(NutritionPlan plan) async {
    final id = plan.id;
    if (id == null) throw StateError('save needs a plan id');
    final data = await _api.put('/api/v1/coach/nutrition-plans/$id', body: {
      'title': plan.title,
      'note': plan.note,
      'meals': [
        for (final meal in plan.meals)
          {
            'name': meal.name,
            if (meal.note.trim().isNotEmpty) 'note': meal.note.trim(),
            'items': [
              for (final item in meal.items)
                {
                  if (item.foodId != null) 'food_id': item.foodId,
                  if (item.foodId == null) 'name': item.name,
                  'amount_g': item.amountG,
                },
            ],
          },
      ],
    });
    if (data is! Map<String, dynamic>) throw StateError('the plan was not saved');
    final saved = data['plan'] as Map<String, dynamic>?;
    return NutritionPlan(
      id: saved?['id'] as String? ?? id,
      title: saved?['title'] as String? ?? plan.title,
      note: saved?['note'] as String? ?? plan.note,
      status: saved?['status'] as String? ?? plan.status,
      meals: plan.meals,
    );
  }

  /// Sends the plan, or sends the edited version again.
  Future<void> send(String planId) async {
    await _api.post('/api/v1/coach/nutrition-plans/$planId/send');
  }
}
