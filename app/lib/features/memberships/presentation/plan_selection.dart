import '../domain/entities/membership_plan.dart';

/// Which tier a price list opens on, and which tier a member already holds.
///
/// These two answers lived inside the coach's profile screen, where they could
/// only be checked by pumping the whole page. They are pure functions over the
/// list, so they live here and are tested on their own.

/// The longest interval on offer: the tier the page marks as the better value.
/// An empty list has nothing to mark, so it answers 0 and the screen shows what
/// it has.
int longestPlanIndex(List<MembershipPlan> plans) {
  var best = 0;
  for (var i = 1; i < plans.length; i++) {
    if (plans[i].intervalMonths > plans[best].intervalMonths) best = i;
  }
  return best;
}

/// The tier that matches the interval the member is on, or null when he holds
/// none or the coach no longer sells it.
///
/// A membership he holds is not a suggestion: it wins over the longest tier.
int? heldTierIndex(List<MembershipPlan> plans, int? heldIntervalMonths) {
  if (heldIntervalMonths == null || plans.isEmpty) return null;
  final index =
      plans.indexWhere((p) => p.intervalMonths == heldIntervalMonths);
  return index >= 0 ? index : null;
}
