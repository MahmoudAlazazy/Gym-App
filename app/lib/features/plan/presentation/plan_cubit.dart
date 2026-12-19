import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/week_plan.dart';
import '../domain/usecases/load_week_plan.dart';

/// One value that means "leave this field as it is", so a copy can clear the
/// nullable failure.
const Object _keep = Object();

/// What the plan screens draw: the week, and which day is selected.
class PlanState {
  const PlanState({
    this.plan,
    this.selectedDay,
    this.busy = false,
    this.failure,
    this.isDemo = false,
  });

  final WeekPlan? plan;

  /// The day he picked. Null means today, which the cubit works out when it is
  /// asked, so a screen that stays open past midnight is not stuck on yesterday.
  final DateTime? selectedDay;

  /// True while the read runs, so a second tap cannot ask twice.
  final bool busy;

  /// The last failure, cleared by the next read.
  final Object? failure;

  final bool isDemo;

  PlanState copyWith({
    WeekPlan? plan,
    Object? selectedDay = _keep,
    bool? busy,
    Object? failure = _keep,
    bool? isDemo,
  }) =>
      PlanState(
        plan: plan ?? this.plan,
        selectedDay: identical(selectedDay, _keep)
            ? this.selectedDay
            : selectedDay as DateTime?,
        busy: busy ?? this.busy,
        failure: identical(failure, _keep) ? this.failure : failure,
        isDemo: isDemo ?? this.isDemo,
      );

  @override
  bool operator ==(Object other) =>
      other is PlanState &&
      identical(other.plan, plan) &&
      other.selectedDay == selectedDay &&
      other.busy == busy &&
      other.failure == failure &&
      other.isDemo == isDemo;

  @override
  int get hashCode => Object.hash(plan, selectedDay, busy, failure, isDemo);
}

/// The plan screens' state, and the two actions that change it: read the week,
/// and pick a day. It calls the use case and nothing else, and keeps nothing
/// outside the state it emits.
class PlanCubit extends Cubit<PlanState> {
  PlanCubit(this._load, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(PlanState(isDemo: _load == null));

  final LoadWeekPlan? _load;
  final DateTime Function() _clock;

  WeekPlan? get plan => state.plan;
  bool get isDemo => state.isDemo;
  bool get busy => state.busy;
  Object? get failure => state.failure;

  /// The selected day, defaulting to today.
  DateTime get selectedDay {
    final selected = state.selectedDay;
    if (selected != null) return selected;
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  void selectDay(DateTime day) {
    final picked = DateTime(day.year, day.month, day.day);
    if (picked == state.selectedDay) return;
    emit(state.copyWith(selectedDay: picked));
  }

  /// One read per visit. A second call while the first is running is ignored,
  /// and a read that failed keeps the week that is already on screen.
  Future<void> load() async {
    final useCase = _load;
    if (useCase == null || state.busy) return;
    emit(state.copyWith(busy: true, failure: null));
    try {
      final plan = await useCase(today: _clock());
      if (isClosed) return;
      emit(state.copyWith(plan: plan, busy: false));
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(failure: error, busy: false));
    }
  }
}
