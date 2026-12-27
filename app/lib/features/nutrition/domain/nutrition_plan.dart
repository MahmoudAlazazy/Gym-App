/// The nutrition plan the coach sent, as the client reads it.
///
/// The rows come from the same tables the coach app writes: a plan, its meals,
/// and the foods in each meal with the amount he set. The numbers on an item were
/// worked out on the server when the coach saved, so what the client reads is
/// the arithmetic the coach saw.
class PlanFood {
  const PlanFood({
    this.id,
    this.foodId,
    required this.name,
    this.nameAr,
    required this.amountG,
    this.kcal,
    this.protein,
    this.carbs,
    this.fat,
  });

  /// The row on the plan, which is what a swap replaces. Null on a row the
  /// server did not send one for.
  final String? id;
  final String? foodId;
  final String name;
  final String? nameAr;
  final double amountG;
  final double? kcal;
  final double? protein;
  final double? carbs;
  final double? fat;

  String get displayName =>
      (nameAr != null && nameAr!.isNotEmpty) ? nameAr! : name;
}

class PlanMeal {
  const PlanMeal({
    required this.id,
    required this.name,
    this.note = '',
    this.foods = const [],
    this.eatenToday = false,
    this.kcal = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });

  final String id;
  final String name;
  final String note;
  final List<PlanFood> foods;
  final bool eatenToday;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
}

class NutritionPlan {
  const NutritionPlan({
    required this.id,
    required this.title,
    this.note = '',
    this.coachName,
    this.meals = const [],
    this.kcal = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });

  final String id;
  final String title;
  final String note;
  final String? coachName;
  final List<PlanMeal> meals;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  int get eatenCount => meals.where((meal) => meal.eatenToday).length;
}
