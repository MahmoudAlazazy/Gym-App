/// One row of `public.nutrition_targets`.
///
/// `source` is 'suggested' until the coach approves; `approvedAt` is what makes
/// it the client's target, and the current_nutrition_target view reads approved
/// rows only.
class NutritionTarget {
  const NutritionTarget({
    required this.id,
    required this.energyKcal,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    required this.source,
    this.approvedAt,
    this.effectiveFrom,
  });

  final String id;
  final int energyKcal;
  final int proteinG;
  final int carbG;
  final int fatG;
  final String source;
  final DateTime? approvedAt;
  final DateTime? effectiveFrom;

  bool get isApproved => approvedAt != null;
}
