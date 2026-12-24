import 'package:flutter/foundation.dart';

import '../domain/nutrition_plan.dart';
import '../domain/nutrition_source.dart';

/// The plan the client is on, which meal and which item are mid-request, and
/// whether the read is running or failed.
///
/// It was twelve setState calls on the screen. The screen listens now and keeps
/// the snackbars, which need a context.
class NutritionPlanController extends ChangeNotifier {
  NutritionPlanController({required this.repository});

  final NutritionSource repository;

  NutritionPlan? plan;
  bool loading = true;
  bool failed = false;
  String? busyMealId;
  String? busyItemId;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    _change(() {
      loading = true;
      failed = false;
    });
    try {
      final loaded = await repository.plan();
      if (_disposed) return;
      _change(() {
        plan = loaded;
        loading = false;
      });
    } catch (_) {
      if (_disposed) return;
      _change(() {
        failed = true;
        loading = false;
      });
    }
  }

  /// Ticks a meal as eaten. The tick is a fact on the server, so the plan is
  /// read back rather than guessing what the totals now say. False means the
  /// write failed and the page should say so.
  Future<bool> toggle(PlanMeal meal, bool eaten) async {
    if (busyMealId != null) return true;
    _change(() => busyMealId = meal.id);
    try {
      await repository.setEaten(meal.id, eaten: eaten);
      if (_disposed) return true;
      final fresh = await repository.plan();
      if (_disposed) return true;
      _change(() {
        plan = fresh;
        busyMealId = null;
      });
      return true;
    } catch (_) {
      if (_disposed) return false;
      _change(() => busyMealId = null);
      return false;
    }
  }

  /// One item replaced, then the whole plan redrawn from the server's answer:
  /// the calories are the server's arithmetic, not the screen's.
  Future<bool> swapItem(
      String foodId, String chosenFoodId, double grams) async {
    if (busyItemId != null) return true;
    _change(() => busyItemId = foodId);
    try {
      final fresh = await repository.swapItem(foodId, chosenFoodId, grams);
      if (_disposed) return true;
      _change(() {
        if (fresh != null) plan = fresh;
        busyItemId = null;
      });
      return true;
    } catch (_) {
      if (_disposed) return false;
      _change(() => busyItemId = null);
      return false;
    }
  }

  /// A whole meal replaced with one food: the coach's items are set aside on the
  /// server, never deleted.
  Future<bool> swapMeal(
      String mealId, String chosenFoodId, double grams) async {
    if (busyMealId != null) return true;
    _change(() => busyMealId = mealId);
    try {
      final fresh = await repository.swapMeal(mealId, chosenFoodId, grams);
      if (_disposed) return true;
      _change(() {
        if (fresh != null) plan = fresh;
        busyMealId = null;
      });
      return true;
    } catch (_) {
      if (_disposed) return false;
      _change(() => busyMealId = null);
      return false;
    }
  }
}
