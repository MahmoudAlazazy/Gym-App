import '../../../../core/utils/formatters.dart';

/// A membership a coach sells, and the one the client holds.
///
/// Prices are EGP in minor units in the database and only formatted at the edge,
/// so nothing in the app does arithmetic on a display string.
class MembershipPlan {
  const MembershipPlan({
    required this.id,
    required this.coachId,
    required this.name,
    required this.priceMinor,
    required this.intervalMonths,
    this.description,
    this.sessionsPerMonth,
    this.features = const [],
  });

  final String id;

  /// The coach who sells it. The subscription row needs him, and a plan never
  /// travels without him: there is no public price list.
  final String coachId;
  final String name;

  /// Piastres: 49900 is EGP 499.
  final int priceMinor;
  final int intervalMonths;
  final String? description;
  final int? sessionsPerMonth;
  final List<String> features;

  bool get isMonthly => intervalMonths == 1;

  /// "EGP 499", the way the rest of the app shows a price.
  String get priceText => Formatters.egp(priceMinor);
}

/// The client's active membership, or null when he has none.
class ActiveMembership {
  const ActiveMembership({
    required this.planName,
    this.coachId,
    required this.priceMinor,
    required this.intervalMonths,
    required this.status,
    this.renewsOn,
    this.coachName,
    this.id,
    this.receiptPath,
  });

  /// The coach it is with, so a pending request can be found again when he
  /// reopens the app and lands on that coach's page.
  final String? coachId;
  final String planName;
  final int priceMinor;
  final int intervalMonths;
  final String status;
  final DateTime? renewsOn;
  final String? coachName;

  /// The row's own id, which is what cancelling names.
  final String? id;

  /// Set once a receipt was sent for review. Null before that.
  final String? receiptPath;

  bool get isPending => status == 'pending';
  bool get isActive => status == 'active' || status == 'past_due';
  bool get isExpired => status == 'expired' || status == 'canceled';
}

/// What the memberships screen shows in one read.
class MembershipOffers {
  const MembershipOffers({
    required this.plans,
    this.active,
    this.pending,
    this.coachName,
    this.coachAvatarUrl,
  });

  final List<MembershipPlan> plans;

  /// What he holds now, if anything.
  final ActiveMembership? active;

  /// A receipt he sent that nobody has reviewed yet. Not a membership: the app
  /// must not treat it as one, and the screen says so.
  final ActiveMembership? pending;
  final String? coachName;

  /// His photo, when the account has one. Null falls back to the placeholder.
  final String? coachAvatarUrl;

  bool get hasCoach => coachName != null;
  bool get hasMembership => active != null;
}
