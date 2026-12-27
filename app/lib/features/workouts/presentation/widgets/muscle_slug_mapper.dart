/// Maps the catalogue's muscle words onto the body diagram's slugs.
/// Anything unknown is ignored rather than guessed.
const Map<String, String> _muscleToSlug = {
  'pectorals': 'chest',
  'chest': 'chest',
  'upper chest': 'upperChest',
  'lower chest': 'lowerChest',
  'delts': 'deltoids',
  'deltoids': 'deltoids',
  'shoulders': 'deltoids',
  'front deltoid': 'frontDeltoid',
  'rear deltoid': 'rearDeltoid',
  'triceps': 'triceps',
  'biceps': 'biceps',
  'forearms': 'forearm',
  'forearm': 'forearm',
  'lats': 'upperBack',
  'upper back': 'upperBack',
  'back': 'upperBack',
  'traps': 'trapezius',
  'trapezius': 'trapezius',
  'rhomboids': 'rhomboids',
  'lower back': 'lowerBack',
  'spine': 'lowerBack',
  'abs': 'abs',
  'abdominals': 'abs',
  'upper abs': 'upperAbs',
  'lower abs': 'lowerAbs',
  'obliques': 'obliques',
  'serratus anterior': 'serratus',
  'glutes': 'gluteal',
  'gluteal': 'gluteal',
  'hamstrings': 'hamstring',
  'quadriceps': 'quadriceps',
  'quads': 'quadriceps',
  'adductors': 'adductors',
  'abductors': 'gluteal',
  'calves': 'calves',
  'tibialis': 'tibialis',
  'hip flexors': 'hipFlexors',
  'neck': 'neck',
  'cardiovascular system': '',
};

/// Slugs to highlight for one exercise. [primary] gets full red, [secondary] a
/// tint. Returns slugs the diagram actually knows.
Set<String> muscleSlugs(Iterable<String> words) {
  final out = <String>{};
  for (final w in words) {
    final slug = _muscleToSlug[w.trim().toLowerCase()];
    if (slug != null && slug.isNotEmpty) out.add(slug);
  }
  return out;
}

/// The diagram side a slug lives on, so the right view is shown first.
bool isBackMuscle(String slug) => const {
      'upperBack',
      'trapezius',
      'upperTrapezius',
      'lowerTrapezius',
      'rhomboids',
      'lowerBack',
      'gluteal',
      'hamstring',
      'triceps',
      'rearDeltoid',
      'calves',
    }.contains(slug);
