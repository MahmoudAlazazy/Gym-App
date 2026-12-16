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
    this.nameAr,
    this.featuresAr = const [],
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

  /// What the coach wrote in Arabic, when he wrote it. Empty means the English
  /// is all there is, and then the Arabic build shows that rather than nothing.
  final String? nameAr;
  final List<String> featuresAr;

  /// The name to draw in this language.
  String nameFor(bool arabic) {
    final own = nameAr?.trim();
    return arabic && own != null && own.isNotEmpty ? own : name;
  }

  /// The feature lines to draw in this language: the coach's own Arabic list
  /// when he wrote one, the English list otherwise. Never a half-translated mix.
  List<String> featuresFor(bool arabic) {
    final own = [
      for (final f in featuresAr)
        if (f.trim().isNotEmpty) f.trim(),
    ];
    return arabic && own.isNotEmpty ? own : features;
  }

  bool get isMonthly => intervalMonths == 1;

  /// "EGP 499", the way the rest of the app shows a price.
  String priceTextIn(bool arabic) =>
      Formatters.egp(priceMinor, arabic: arabic);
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
