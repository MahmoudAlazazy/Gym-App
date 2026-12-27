/// A coach as the marketplace shows him.
///
/// Only a listed coach reaches this entity: `is_listed` is the directory flag
/// and approval sets it. Prices are EGP in minor units, formatted at the UI edge.
class Coach {
  const Coach({
    required this.id,
    required this.headline,
    this.bio,
    this.displayName,
    this.specialty,
    this.yearsExperience,
    this.rating = 5.0,
    this.reviewsCount = 0,
    this.clientsCount = 0,
    this.sessionsPerWeek,
    this.avatarUrl,
    this.coverUrl,
    this.priceMinor,
    this.isSubscribed = false,
  });

  final String id;

  /// Null until the directory carries a name for the coach. The screen shows a
  /// placeholder rather than inventing one.
  final String? displayName;
  final String? headline;

  /// What he wrote about how he trains people. Null when he left it empty, and
  /// then the page says so instead of inventing a paragraph.
  final String? bio;
  final String? specialty;
  final int? yearsExperience;

  /// Sessions he completed per week over the last four weeks. Null when he has
  /// completed none, and then the card is left out rather than shown as a zero.
  final double? sessionsPerWeek;
  final double rating;
  final int reviewsCount;
  final int clientsCount;

  /// The coach's own photo, the one he uploaded to his account. This is what
  /// every card and his page show; there is no cover picture.
  final String? avatarUrl;

  /// Kept because the directory still carries the column. Nothing draws it.
  final String? coverUrl;

  /// The cheapest active plan for this coach, in piastres. Null when he has no
  /// plan yet, which the card shows as "no plan yet" rather than EGP 0.
  final int? priceMinor;

  /// True while this client's subscription to this coach is active. The list
  /// reads it from the live subscription, so the badge clears when it ends.
  final bool isSubscribed;
}
