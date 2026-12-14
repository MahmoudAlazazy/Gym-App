/// A coach as the marketplace shows him.
///
/// Only a listed coach reaches this entity: `is_listed` is the directory flag
/// and approval sets it. Prices are EGP in minor units, formatted at the UI edge.
class Coach {
  const Coach({
    required this.id,
    required this.headline,
    this.displayName,
    this.specialty,
    this.yearsExperience,
    this.rating = 5.0,
    this.reviewsCount = 0,
    this.clientsCount = 0,
    this.coverUrl,
    this.priceMinor,
  });

  final String id;

  /// Null until the directory carries a name for the coach. The screen shows a
  /// placeholder rather than inventing one.
  final String? displayName;
  final String? headline;
  final String? specialty;
  final int? yearsExperience;
  final double rating;
  final int reviewsCount;
  final int clientsCount;
  final String? coverUrl;

  /// The cheapest active plan for this coach, in piastres. Null when he has no
  /// plan yet, which the card shows as "no plan yet" rather than EGP 0.
  final int? priceMinor;
}
