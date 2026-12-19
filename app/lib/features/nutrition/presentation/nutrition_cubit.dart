import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/api_nutrition_repository.dart';
import '../domain/nutrition_plan.dart';
import 'food_pick.dart';

/// What the nutrition page draws: the plan the coach set, and which row is
/// waiting on the server right now.
class NutritionState {
  const NutritionState({
    this.plan,
    this.loading = true,
    this.failed = false,
    this.busyMealId,
    this.busyItemId,
  });

  final NutritionPlan? plan;
  final bool loading;

  /// True only when the read failed. It is not the same as an empty plan.
  final bool failed;

  /// The meal whose tick is being written, so its row can show that and no
  /// second tap starts another write.
  final String? busyMealId;

  /// The food row whose swap is being written.
  final String? busyItemId;
}

/// The nutrition page's state, and the three actions that change it: read the
/// plan, tick a meal as eaten, and swap a food. The repository is the only
/// thing it talks to.
class NutritionCubit extends Cubit<NutritionState> {
  NutritionCubit(this._repository) : super(const NutritionState());

  final ApiNutritionRepository _repository;

  Future<void> load() async {
    emit(const NutritionState());
    try {
      final plan = await _repository.plan();
      emit(NutritionState(plan: plan, loading: false));
    } catch (_) {
      emit(const NutritionState(loading: false, failed: true));
    }
  }

  /// Returns false when the write failed, so the screen can say so.
  Future<bool> setEaten(String mealId, {required bool eaten}) async {
    if (state.busyMealId != null) return true;
    emit(NutritionState(
      plan: state.plan,
      loading: state.loading,
      failed: state.failed,
      busyMealId: mealId,
      busyItemId: state.busyItemId,
    ));
    try {
      await _repository.setEaten(mealId, eaten: eaten);
      // The tick is a fact on the server; read the plan back rather than guess
      // what the totals now say.
      final plan = await _repository.plan();
      emit(NutritionState(plan: plan, loading: false));
      return true;
    } catch (_) {
      emit(NutritionState(
        plan: state.plan,
        loading: false,
        failed: state.failed,
        busyItemId: state.busyItemId,
      ));
      return false;
    }
  }

  /// Swaps one food for what he picked. Returns false when it did not land.
  Future<bool> swapItem(String foodId, FoodPick choice) async {
    if (state.busyItemId != null) return true;
    emit(NutritionState(
      plan: state.plan,
      loading: state.loading,
      failed: state.failed,
      busyMealId: state.busyMealId,
      busyItemId: foodId,
    ));
    try {
      final plan = await _repository.swapItem(foodId, choice.foodId, choice.grams);
      emit(NutritionState(plan: plan ?? state.plan, loading: false));
      return true;
    } catch (_) {
      emit(NutritionState(
        plan: state.plan,
        loading: false,
        failed: state.failed,
        busyMealId: state.busyMealId,
      ));
      return false;
    }
  }

  /// Swaps a whole meal for what he picked. Returns false when it did not land.
  Future<bool> swapMeal(String mealId, FoodPick choice) async {
    if (state.busyMealId != null) return true;
    emit(NutritionState(
      plan: state.plan,
      loading: state.loading,
      failed: state.failed,
      busyMealId: mealId,
      busyItemId: state.busyItemId,
    ));
    try {
      final plan = await _repository.swapMeal(mealId, choice.foodId, choice.grams);
      emit(NutritionState(plan: plan ?? state.plan, loading: false));
      return true;
    } catch (_) {
      emit(NutritionState(
        plan: state.plan,
        loading: false,
        failed: state.failed,
        busyItemId: state.busyItemId,
      ));
      return false;
    }
  }
}
