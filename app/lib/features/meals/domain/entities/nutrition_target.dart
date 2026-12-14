/// The client's nutrition target. Only ever the coach's number: the app may
/// compute a suggestion, but a suggestion is not a target until he approves it.
class NutritionTarget {
  const NutritionTarget({
    required this.effectiveFrom,
    required this.energyKcal,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    this.fibreG,
    this.approvedByCoach = false,
  });

  final DateTime effectiveFrom;
  final double energyKcal;
  final double proteinG;
  final double carbG;
  final double fatG;
  final double? fibreG;

  /// True only for a row the coach approved. A computed suggestion carries
  /// false and is shown to the coach, never to the client as his target.
  final bool approvedByCoach;
}
