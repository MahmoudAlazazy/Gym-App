/// One ready-made program, as the catalogue publishes it.
///
/// The card shows the split as its title and the facts underneath, so [split]
/// is the short name ("Push/Pull/Legs") and [title] is the catalogue's full one
/// ("Beginner Push/Pull/Legs (Gym Equipment)").
class ProgramSummary {
  const ProgramSummary({
    required this.id,
    required this.split,
    required this.title,
    required this.routineCount,
    this.level,
    this.equipment,
    this.goal,
    this.muscles = const [],
  });

  final String id;
  final String split;
  final String title;
  final int routineCount;

  /// 'beginner' | 'intermediate' | 'advanced'. Null where the catalogue does
  /// not state one, and then the card simply does not show a level.
  final String? level;

  /// 'gym' | 'dumbbell' | 'none'. Null for the same reason.
  final String? equipment;

  /// 'lose_weight' | 'build_muscle' | 'get_in_shape' | 'general_fitness', the
  /// app's own goal words. Every visible program carries one.
  final String? goal;

  /// The muscle words the card carries, as the catalogue spells them.
  final List<String> muscles;
}

/// One page of the catalogue, with the total the filter button reads.
class ProgramPage {
  const ProgramPage({
    this.items = const [],
    this.total = 0,
    this.hasMore = false,
  });

  final List<ProgramSummary> items;
  final int total;
  final bool hasMore;
}
