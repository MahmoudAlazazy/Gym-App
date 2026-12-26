import 'package:flutter_bloc/flutter_bloc.dart';

import '../nutrition_math.dart';
import '../nutrition_plan.dart';

/// What the plan screen needs from the API, and nothing else.
///
/// The cubit talks to this rather than to the repository class, so a test can
/// hand it a plan and watch what the screen would have drawn, without a widget
/// tree or a server.
abstract interface class NutritionPlanSource {
  Future<NutritionPlan?> forClient(String clientId);
  Future<String> create({required String clientId, required String title});
  Future<NutritionPlan> save(NutritionPlan plan);
  Future<void> send(String planId);
}

/// What went wrong, in the screen's own words rather than the exception's.
enum NutritionPlanFailure {
  /// The build has no API, so there is no plan to read.
  noServer,

  /// The plan could not be read.
  load,

  /// The plan could not be written.
  save,
}

/// What the coach was last told after a write.
enum NutritionPlanFlash { saved, sent }

/// One client's plan as the screen draws it.
class NutritionPlanState {
  const NutritionPlanState({
    this.plan,
    this.loading = true,
    this.busy = false,
    this.failure,
    this.flash,
  });

  final NutritionPlan? plan;
  final bool loading;
  final bool busy;
  final NutritionPlanFailure? failure;
  final NutritionPlanFlash? flash;

  NutritionPlanState copyWith({
    NutritionPlan? plan,
    bool? loading,
    bool? busy,
    NutritionPlanFailure? failure,
    bool clearFailure = false,
    NutritionPlanFlash? flash,
    bool clearFlash = false,
  }) =>
      NutritionPlanState(
        plan: plan ?? this.plan,
        loading: loading ?? this.loading,
        busy: busy ?? this.busy,
        failure: clearFailure ? null : (failure ?? this.failure),
        flash: clearFlash ? null : (flash ?? this.flash),
      );
}

/// The plan a coach is building for one client: reading it, changing it and
/// writing it back.
///
/// The screen keeps what is only ever its own: the text fields being typed in,
/// the dialogs, and which sheet is open. Everything that is the plan lives here,
/// so a rule about meals or amounts can be tested without a widget tree.
class NutritionPlanCubit extends Cubit<NutritionPlanState> {
  NutritionPlanCubit(
    this._repo, {
    required this.clientId,
    required this.clientName,
    required this.defaultTitle,
  }) : super(const NutritionPlanState());

  final NutritionPlanSource? _repo;
  final String clientId;
  final String clientName;

  /// The title a new plan starts with: the client's name and the word for
  /// "plan", in the language the app is in.
  final String defaultTitle;

  NutritionPlan? get plan => state.plan;

  Future<void> load() async {
    final repo = _repo;
    if (repo == null) {
      emit(state.copyWith(loading: false, failure: NutritionPlanFailure.noServer));
      return;
    }
    emit(state.copyWith(loading: true, clearFailure: true, clearFlash: true));
    try {
      final existing = await repo.forClient(clientId);
      emit(state.copyWith(
        plan: existing ?? NutritionPlan(title: defaultTitle),
        loading: false,
        clearFailure: true,
      ));
    } catch (_) {
      emit(state.copyWith(loading: false, failure: NutritionPlanFailure.load));
    }
  }

  /// Writes the plan back. [send] publishes it to the client, which is a
  /// different act from keeping a draft, so the two are told apart here and not
  /// by the screen.
  Future<void> commit({
    required bool send,
    required String title,
    required String note,
  }) async {
    final repo = _repo;
    final plan = state.plan;
    if (repo == null || plan == null || state.busy) return;
    emit(state.copyWith(busy: true, clearFlash: true, clearFailure: true));
    try {
      plan.title = title.trim().isEmpty ? plan.title : title.trim();
      plan.note = note.trim();
      plan.id ??= await repo.create(clientId: clientId, title: plan.title);
      final saved = await repo.save(plan);
      if (send) await repo.send(saved.id!);
      if (send) plan.status = 'sent';
      emit(state.copyWith(
        busy: false,
        flash: send ? NutritionPlanFlash.sent : NutritionPlanFlash.saved,
        clearFailure: true,
      ));
    } catch (_) {
      emit(state.copyWith(busy: false, failure: NutritionPlanFailure.save));
    }
  }

  void addMeal(String name) {
    final plan = state.plan;
    if (plan == null || name.trim().isEmpty) return;
    plan.meals.add(PlanMeal(name: name.trim()));
    emit(state.copyWith(plan: plan));
  }

  void setMealNote(PlanMeal meal, String note) {
    meal.note = note.trim();
    emit(state.copyWith(plan: state.plan));
  }

  /// The amounts the catalogue gives are per hundred grams; the plan stores what
  /// the coach actually put in the meal, so they are scaled here.
  void addFood(PlanMeal meal, FoodRow food, double grams) {
    meal.items.add(PlanItem(
      foodId: food.id,
      name: food.name,
      nameAr: food.nameAr,
      amountG: grams,
      kcal: scaledPer100(food.kcal, grams),
      protein: scaledPer100(food.protein, grams),
      carbs: scaledPer100(food.carbs, grams),
      fat: scaledPer100(food.fat, grams),
    ));
    emit(state.copyWith(plan: state.plan));
  }

  /// A different amount for a food already in the meal: the numbers move with
  /// it, in proportion, so the total does not lie.
  void setAmount(PlanItem item, double grams) {
    if (item.amountG == 0) return;
    final ratio = grams / item.amountG;
    item.kcal = item.kcal == null ? null : round1(item.kcal! * ratio);
    item.protein = item.protein == null ? null : round1(item.protein! * ratio);
    item.carbs = item.carbs == null ? null : round1(item.carbs! * ratio);
    item.fat = item.fat == null ? null : round1(item.fat! * ratio);
    item.amountG = grams;
    emit(state.copyWith(plan: state.plan));
  }

  void removeItem(PlanMeal meal, PlanItem item) {
    meal.items.remove(item);
    emit(state.copyWith(plan: state.plan));
  }

  void removeMeal(PlanMeal meal) {
    state.plan?.meals.remove(meal);
    emit(state.copyWith(plan: state.plan));
  }
}

/// The catalogue's numbers are per hundred grams.
double? scaledPer100(double? per100, double grams) =>
    per100 == null ? null : round1(per100 * grams / 100);
