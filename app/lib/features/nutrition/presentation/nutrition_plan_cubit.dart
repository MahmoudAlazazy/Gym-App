import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/nutrition_plan.dart';
import '../domain/usecases/nutrition_usecases.dart';

/// One value that means "leave this field as it is", so a copy can clear a
/// nullable field without a second flag for every one of them.
const Object _keep = Object();

/// What the plan page draws: the plan, whether the first read is still running,
/// which row is busy, and what went wrong.
class NutritionPlanState {
  const NutritionPlanState({
    this.plan,
    this.loading = true,
    this.failed = false,
    this.busyMealId,
    this.busyItemId,
    this.actionFailed = false,
    this.isDemo = false,
  });

  final NutritionPlan? plan;

  /// True until the first read answers, so the page shows a spinner rather than
  /// an empty plan.
  final bool loading;

  /// True when the read itself failed: the page offers a retry.
  final bool failed;

  /// The meal whose tick is being written, so its own row shows it and no other.
  final String? busyMealId;

  /// The item being replaced, so its own row shows it.
  final String? busyItemId;

  /// True when a tick or a swap failed. The page says so and clears it; the
  /// plan on screen is left as it was.
  final bool actionFailed;

  final bool isDemo;

  NutritionPlanState copyWith({
    Object? plan = _keep,
    bool? loading,
    bool? failed,
    Object? busyMealId = _keep,
    Object? busyItemId = _keep,
    bool? actionFailed,
    bool? isDemo,
  }) =>
      NutritionPlanState(
        plan: identical(plan, _keep) ? this.plan : plan as NutritionPlan?,
        loading: loading ?? this.loading,
        failed: failed ?? this.failed,
        busyMealId: identical(busyMealId, _keep)
            ? this.busyMealId
            : busyMealId as String?,
        busyItemId: identical(busyItemId, _keep)
            ? this.busyItemId
            : busyItemId as String?,
        actionFailed: actionFailed ?? this.actionFailed,
        isDemo: isDemo ?? this.isDemo,
      );

  @override
  bool operator ==(Object other) =>
      other is NutritionPlanState &&
      identical(other.plan, plan) &&
      other.loading == loading &&
      other.failed == failed &&
      other.busyMealId == busyMealId &&
      other.busyItemId == busyItemId &&
      other.actionFailed == actionFailed &&
      other.isDemo == isDemo;

  @override
  int get hashCode => Object.hash(
      plan, loading, failed, busyMealId, busyItemId, actionFailed, isDemo);
}

/// The plan page's state, and the four actions that change it. It calls use
/// cases and nothing else, and keeps nothing outside the state it emits.
class NutritionPlanCubit extends Cubit<NutritionPlanState> {
  NutritionPlanCubit({
    this.loadPlan,
    this.swapItem,
    this.swapMeal,
    this.setEaten,
  }) : super(NutritionPlanState(isDemo: loadPlan == null));

  final LoadNutritionPlan? loadPlan;
  final SwapNutritionItem? swapItem;
  final SwapNutritionMeal? swapMeal;
  final SetMealEaten? setEaten;

  /// One read per visit. A second call while the first is running is ignored,
  /// and a failed read keeps the plan already on screen.
  Future<void> load() async {
    final useCase = loadPlan;
    if (useCase == null || !state.loading && state.plan != null) return;
    emit(state.copyWith(loading: true, failed: false));
    final result = await useCase();
    if (isClosed) return;
    result.fold(
      (plan) => emit(state.copyWith(plan: plan, loading: false, failed: false)),
      (_) => emit(state.copyWith(loading: false, failed: state.plan == null)),
    );
  }

  /// The tick is a fact on the server, so the plan is read back rather than
  /// guessed at: the totals are the server's arithmetic.
  Future<void> toggle(PlanMeal meal, bool eaten) async {
    final useCase = setEaten;
    final read = loadPlan;
    if (useCase == null || state.busyMealId != null) return;
    emit(state.copyWith(busyMealId: meal.id, actionFailed: false));
    final written = await useCase(mealId: meal.id, eaten: eaten);
    if (isClosed) return;
    if (written.isFailure) {
      emit(state.copyWith(busyMealId: null, actionFailed: true));
      return;
    }
    final plan = read == null ? null : await read();
    if (isClosed) return;
    emit(state.copyWith(
      plan: plan?.valueOrNull ?? state.plan,
      busyMealId: null,
    ));
  }

  Future<void> replaceItem(PlanFood food, String foodId, double grams) async {
    final useCase = swapItem;
    if (useCase == null || food.id == null || state.busyItemId != null) return;
    emit(state.copyWith(busyItemId: food.id, actionFailed: false));
    final result =
        await useCase(itemId: food.id!, foodId: foodId, grams: grams);
    if (isClosed) return;
    result.fold(
      (plan) =>
          emit(state.copyWith(plan: plan ?? state.plan, busyItemId: null)),
      (_) => emit(state.copyWith(busyItemId: null, actionFailed: true)),
    );
  }

  Future<void> replaceMeal(PlanMeal meal, String foodId, double grams) async {
    final useCase = swapMeal;
    if (useCase == null || state.busyMealId != null) return;
    emit(state.copyWith(busyMealId: meal.id, actionFailed: false));
    final result = await useCase(mealId: meal.id, foodId: foodId, grams: grams);
    if (isClosed) return;
    result.fold(
      (plan) =>
          emit(state.copyWith(plan: plan ?? state.plan, busyMealId: null)),
      (_) => emit(state.copyWith(busyMealId: null, actionFailed: true)),
    );
  }

  /// The page shows the sentence once and clears the flag.
  void clearActionFailure() {
    if (!state.actionFailed) return;
    emit(state.copyWith(actionFailed: false));
  }
}
