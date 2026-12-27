/// One tier the coach sells: what the client picks on the coach's profile.
///
/// The same row the client app lists, so a price changed here is the price he
/// sees there.
class CoachPlan {
  const CoachPlan({
    required this.id,
    required this.name,
    this.description,
    required this.priceCents,
    this.currency = 'EGP',
    required this.intervalMonths,
    this.sessionsPerMonth,
    this.features = const [],
    this.isActive = true,
    this.sortOrder = 0,
    this.reviewStatus = 'approved',
    this.reviewNote,
    this.nameAr,
    this.featuresAr = const [],
  });

  final String id;
  final String name;
  final String? description;
  final int priceCents;
  final String currency;
  final int intervalMonths;
  final int? sessionsPerMonth;
  final List<String> features;

  /// A retired tier stays on the list so the coach can bring it back, but it is
  /// not offered to anyone new.
  final bool isActive;
  final int sortOrder;

  /// Where the tier stands with the club: 'pending', 'approved' or 'rejected'.
  /// A client only ever sees an approved one.
  final String reviewStatus;

  /// What the admin wrote when he refused it, for the coach to fix.
  final String? reviewNote;

  /// The same tier in Arabic, for a client reading the app in Arabic.
  final String? nameAr;
  final List<String> featuresAr;

  bool get isPending => reviewStatus == 'pending';
  bool get isRejected => reviewStatus == 'rejected';
  bool get isApproved => reviewStatus == 'approved';
}

/// What the editor sends. The id is null for a new tier.
class CoachPlanDraft {
  const CoachPlanDraft({
    this.id,
    required this.name,
    this.description,
    required this.priceCents,
    required this.intervalMonths,
    this.sessionsPerMonth,
    this.features = const [],
    this.nameAr,
    this.featuresAr = const [],
  });

  final String? id;
  final String name;
  final String? description;
  final int priceCents;
  final int intervalMonths;
  final int? sessionsPerMonth;
  final List<String> features;
  final String? nameAr;
  final List<String> featuresAr;
}
