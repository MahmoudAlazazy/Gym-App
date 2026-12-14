import '../entities/week_plan.dart';

/// The client's own week of training.
abstract interface class WeekPlanRepository {
  /// Null when no program has been assigned.
  Future<WeekPlan?> current({required DateTime today});
}
