/// A nutrition plan as the coach's editor holds it, and the numbers the
/// catalogue gives for one food.
///
/// The plan is the same fact on both sides: the coach app builds it and the
/// client app reads it back from the same rows. Amounts are grams, and every
/// number on an item is the food's per-100 g value scaled to that amount, worked
/// out by the server when the plan is saved. The editor keeps its own running
/// total from the catalogue rows it already has, so the coach sees the number
/// move as he types instead of waiting for a save.
library;

class FoodRow {
  const FoodRow({
    required this.id,
    required this.name,
    this.nameAr,
    required this.kcal,
    this.protein,
    this.carbs,
    this.fat,
  });

  /// The catalogue row's own id, which is what a plan item points at.
  final String id;
  final String name;
  final String? nameAr;
  final double kcal;
  final double? protein;
  final double? carbs;
  final double? fat;

  String get displayName => (nameAr != null && nameAr!.isNotEmpty) ? nameAr! : name;
}

class PlanItem {
  PlanItem({
    this.foodId,
    required this.name,
    this.nameAr,
    required this.amountG,
    this.kcal,
    this.protein,
    this.carbs,
    this.fat,
  });

  String? foodId;
  String name;
  String? nameAr;
  double amountG;
  double? kcal;
  double? protein;
  double? carbs;
  double? fat;

  String get displayName => (nameAr != null && nameAr!.isNotEmpty) ? nameAr! : name;
}

class PlanMeal {
  PlanMeal({required this.name, this.note = '', List<PlanItem>? items}) : items = items ?? [];

  String name;
  String note;
  final List<PlanItem> items;

  double get kcal => items.fold(0, (total, item) => total + (item.kcal ?? 0));
  double get protein => items.fold(0, (total, item) => total + (item.protein ?? 0));
  double get carbs => items.fold(0, (total, item) => total + (item.carbs ?? 0));
  double get fat => items.fold(0, (total, item) => total + (item.fat ?? 0));
}

class NutritionPlan {
  NutritionPlan({this.id, required this.title, this.note = '', this.status = 'draft', List<PlanMeal>? meals})
      : meals = meals ?? [];

  String? id;
  String title;
  String note;
  String status;
  final List<PlanMeal> meals;

  bool get isSent => status == 'sent';

  double get kcal => meals.fold(0, (total, meal) => total + meal.kcal);
  double get protein => meals.fold(0, (total, meal) => total + meal.protein);
  double get carbs => meals.fold(0, (total, meal) => total + meal.carbs);
  double get fat => meals.fold(0, (total, meal) => total + meal.fat);
}
