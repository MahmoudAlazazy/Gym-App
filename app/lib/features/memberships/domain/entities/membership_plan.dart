/// A membership a coach sells, and the one the client holds.
///
/// Prices are EGP in minor units in the database and only formatted at the edge,
/// so nothing in the app does arithmetic on a display string.
class MembershipPlan {
  const MembershipPlan({
    required this.id,
    required this.name,
    required this.priceMinor,
    required this.intervalMonths,
    this.description,
    this.sessionsPerMonth,
    this.features = const [],
  });

  final String id;
  final String name;

  /// Piastres: 49900 is EGP 499.
  final int priceMinor;
  final int intervalMonths;
  final String? description;
  final int? sessionsPerMonth;
  final List<String> features;

  bool get isMonthly => intervalMonths == 1;
}

/// The client's active membership, or null when he has none.
class ActiveMembership {
  const ActiveMembership({
    required this.planName,
    required this.priceMinor,
    required this.intervalMonths,
    required this.status,
    this.renewsOn,
    this.coachName,
  });

  final String planName;
  final int priceMinor;
  final int intervalMonths;
  final String status;
  final DateTime? renewsOn;
  final String? coachName;
}

/// What the memberships screen shows in one read.
class MembershipOffers {
  const MembershipOffers({required this.plans, this.active, this.coachName});

  final List<MembershipPlan> plans;
  final ActiveMembership? active;
  final String? coachName;

  bool get hasCoach => coachName != null;
}
