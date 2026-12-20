import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/week_plan.dart';
import '../domain/usecases/load_week_plan.dart';

/// The plan screen's state: the week, which day is selected, and why the week
/// is not there when it is not. Immutable, so a rebuild cannot show one week's
/// rows under another week's header.
class WeekPlanState {
  const WeekPlanState({
    this.plan,
    this.selectedDay,
    this.busy = false,
    this.failure,
  });

  const WeekPlanState.initial() : this();

  final WeekPlan? plan;
  final DateTime? selectedDay;
  final bool busy;
  final Object? failure;
}

/// Reads the week, and remembers the day the client picked.
class WeekPlanCubit extends Cubit<WeekPlanState> {
  WeekPlanCubit(this._load, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(const WeekPlanState.initial());

  final LoadWeekPlan? _load;
  final DateTime Function() _clock;

  bool get isDemo => _load == null;

  /// The selected day, defaulting to today.
  DateTime get selectedDay {
    final selected = state.selectedDay;
    if (selected != null) return selected;
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  void selectDay(DateTime day) => emit(WeekPlanState(
        plan: state.plan,
        selectedDay: DateTime(day.year, day.month, day.day),
        busy: state.busy,
        failure: state.failure,
      ));

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    emit(WeekPlanState(
        plan: state.plan,
        selectedDay: state.selectedDay,
        busy: true));
    try {
      emit(WeekPlanState(
        plan: await useCase(today: _clock()),
        selectedDay: state.selectedDay,
      ));
    } catch (e) {
      emit(WeekPlanState(
          plan: state.plan, selectedDay: state.selectedDay, failure: e));
    }
  }
}
