import '../entities/membership_plan.dart';

/// One coach's memberships, for a client who has not chosen him yet.
///
/// A plan belongs to a coach, so there is no public price list: the offers are
/// asked for by coach id, and the client picks from that coach's own tiers.
abstract interface class CoachPlansSource {
  Future<List<MembershipPlan>> plansFor(String coachId);
}
