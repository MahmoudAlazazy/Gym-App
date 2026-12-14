/// A client's nutrition targets as the coach sees them: the numbers he is on
/// now, and a suggestion still waiting for a decision.
///
/// `source` is 'suggested' until a coach approves; `approvedAt` is what makes a
/// row the client's target, and the client's own screen reads approved rows only.
class CoachNutritionTarget {
  const CoachNutritionTarget({
    required this.id,
    required this.energyKcal,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    this.fibreG,
    required this.source,
    this.approvedAt,
    this.effectiveFrom,
    this.createdAt,
    this.inputs,
  });

  final String id;
  final int energyKcal;
  final int proteinG;
  final int carbG;
  final int fatG;
  final int? fibreG;

  /// 'suggested' or 'coach': the two values the table allows.
  final String source;

  /// Set on the row the client is on; null on a suggestion.
  final DateTime? approvedAt;
  final DateTime? effectiveFrom;

  /// When the row was written. It is how a suggestion is known to be newer than
  /// the target the coach already approved.
  final DateTime? createdAt;

  /// What a suggestion was worked out from. Null on a target the coach set.
  final TargetInputs? inputs;

  bool get isApproved => approvedAt != null;
}

/// The inputs a suggested target was calculated from, so the coach judges the
/// numbers instead of trusting them.
class TargetInputs {
  const TargetInputs({
    this.weightKg,
    this.goal,
    this.daysPerWeek,
    this.heightCm,
    this.age,
    this.usedFallbackWeight = false,
  });

  final double? weightKg;

  /// The database spelling: 'lose_weight', 'build_muscle', 'get_in_shape',
  /// 'general_fitness'.
  final String? goal;

  final int? daysPerWeek;
  final double? heightCm;
  final int? age;

  /// True when the weight behind the suggestion was a default because the
  /// client had not weighed in.
  final bool usedFallbackWeight;

  bool get isEmpty =>
      weightKg == null && goal == null && daysPerWeek == null && heightCm == null && age == null;
}

/// The numbers a coach approves: a suggestion arrives as these, and the coach
/// sends them back edited or untouched.
class TargetNumbers {
  const TargetNumbers({
    required this.energyKcal,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    this.fibreG,
  });

  final int energyKcal;
  final int proteinG;
  final int carbG;
  final int fatG;
  final int? fibreG;

  /// What is already stored, as the starting point of an edit.
  factory TargetNumbers.of(CoachNutritionTarget target) => TargetNumbers(
        energyKcal: target.energyKcal,
        proteinG: target.proteinG,
        carbG: target.carbG,
        fatG: target.fatG,
        fibreG: target.fibreG,
      );
}

/// One client's targets in one read: what he is on, and the suggestion that is
/// still a decision for the coach.
class ClientTargets {
  const ClientTargets({this.approved, this.suggested});

  /// The row the client is on now.
  final CoachNutritionTarget? approved;

  /// A suggestion newer than the approved target. A suggestion the coach has
  /// already answered is not offered again.
  final CoachNutritionTarget? suggested;

  bool get isEmpty => approved == null && suggested == null;

  /// The numbers an approval starts from: the suggestion when there is one,
  /// otherwise the target he is on.
  CoachNutritionTarget? get startingPoint => suggested ?? approved;

  /// Reads the rows one client's detail returns, in any order.
  static ClientTargets from(List<CoachNutritionTarget> rows) {
    final approved = _latest(rows.where((row) => row.isApproved));
    final pending = _latest(rows.where((row) => !row.isApproved));
    final stillOpen = pending != null && (approved == null || _isAfter(pending, approved));
    return ClientTargets(approved: approved, suggested: stillOpen ? pending : null);
  }

  static CoachNutritionTarget? _latest(Iterable<CoachNutritionTarget> rows) {
    CoachNutritionTarget? latest;
    for (final row in rows) {
      if (latest == null || _isAfter(row, latest)) latest = row;
    }
    return latest;
  }

  /// Rows that carry no time at all cannot be ordered, so the later read wins
  /// and a suggestion with no date is offered rather than hidden.
  static bool _isAfter(CoachNutritionTarget a, CoachNutritionTarget b) {
    final left = a.createdAt ?? a.effectiveFrom;
    final right = b.createdAt ?? b.effectiveFrom;
    if (left == null) return right == null;
    if (right == null) return true;
    return left.isAfter(right);
  }
}
