import '../entities/membership_plan.dart';
import '../repositories/coach_plans_source.dart';

/// What one coach sells, asked for by the coach the client opened.
class LoadCoachPlans {
  const LoadCoachPlans(this._source);

  final CoachPlansSource _source;

  Future<List<MembershipPlan>> call(String coachId) =>
      _source.plansFor(coachId);
}
