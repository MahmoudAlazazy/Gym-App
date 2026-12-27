import '../entities/week_plan.dart';
import '../repositories/week_plan_repository.dart';

class LoadWeekPlan {
  const LoadWeekPlan(this._repository);

  final WeekPlanRepository _repository;

  Future<WeekPlan?> call({required DateTime today}) =>
      _repository.current(today: today);
}
