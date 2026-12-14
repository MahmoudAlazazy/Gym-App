import '../../domain/entities/week_plan.dart';

/// What the plan screen needs, from whichever backend answers.
abstract class WeekPlanDataSource {
  Future<WeekPlan?> current({required DateTime today});
}
