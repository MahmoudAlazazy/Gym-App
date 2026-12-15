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
  });

  final String? id;
  final String name;
  final String? description;
  final int priceCents;
  final int intervalMonths;
  final int? sessionsPerMonth;
  final List<String> features;
}
