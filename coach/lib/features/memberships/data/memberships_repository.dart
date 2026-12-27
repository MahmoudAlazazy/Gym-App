import '../domain/coach_plan.dart';
import '../domain/coach_subscription.dart';

/// The coach's side of memberships: the tiers he sells, the memberships his
/// clients hold, and what he earned.
abstract class MembershipsRepository {
  Future<List<CoachPlan>> plans();

  /// Creates a tier, or edits one when the draft carries an id.
  Future<void> savePlan(CoachPlanDraft draft);

  /// Takes a tier off the list without losing it.
  Future<void> retirePlan(String id);

  Future<List<CoachSubscription>> subscriptions();

  Future<CoachEarnings> earnings();
}
