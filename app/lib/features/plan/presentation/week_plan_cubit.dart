import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/week_plan.dart';
import '../domain/usecases/load_week_plan.dart';

/// What the plan screens draw: the week the coach set, and the day he is
/// looking at.
class WeekPlanState {
  const WeekPlanState({
    this.plan,
    this.selectedDay,
    this.busy = false,
    this.failure,
    this.isDemo = false,
  });

  final WeekPlan? plan;
  final DateTime? selectedDay;
  final bool busy;

  /// The last failure, cleared by the next read.
  final Object? failure;
  final bool isDemo;
}

/// The plan's state, and the two actions that change it: read the week, and
/// pick a day. It calls use cases and nothing else.
class WeekPlanCubit extends Cubit<WeekPlanState> {
  WeekPlanCubit(this._load, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(WeekPlanState(isDemo: _load == null));

  final LoadWeekPlan? _load;
  final DateTime Function() _clock;

  WeekPlan? get plan => state.plan;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get isDemo => state.isDemo;

  /// The selected day, defaulting to today.
  DateTime get selectedDay {
    final selected = state.selectedDay;
    if (selected != null) return selected;
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  void selectDay(DateTime day) {
    emit(WeekPlanState(
      plan: state.plan,
      selectedDay: DateTime(day.year, day.month, day.day),
      failure: state.failure,
      isDemo: state.isDemo,
    ));
  }

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null || state.busy) return;
    emit(WeekPlanState(
      plan: state.plan,
      selectedDay: state.selectedDay,
      busy: true,
      isDemo: state.isDemo,
    ));
    try {
      final plan = await useCase(today: _clock());
      emit(WeekPlanState(
        plan: plan,
        selectedDay: state.selectedDay,
        isDemo: state.isDemo,
      ));
    } catch (error) {
      emit(WeekPlanState(
        plan: state.plan,
        selectedDay: state.selectedDay,
        failure: error,
        isDemo: state.isDemo,
      ));
    }
  }
}
