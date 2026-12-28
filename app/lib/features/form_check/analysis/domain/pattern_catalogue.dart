import 'pattern.dart';

/// One exercise as the catalogue describes it, which is all the mapping needs.
class ExerciseRef {
  const ExerciseRef({
    this.id = '',
    required this.name,
    this.bodyPart = '',
    this.equipment = '',
    this.target = '',
    this.category = '',
  });

  final String id;
  final String name;
  final String bodyPart;
  final String equipment;
  final String target;
  final String category;

  String get lowerName => name.toLowerCase();
}

/// How a movement was placed, and on what evidence.
enum PatternSource {
  /// A word in the exercise's own name says what the movement is.
  name,

  /// The name says nothing usable, but the muscle it trains does.
  target,

  /// Nothing in the catalogue entry identifies the movement, so the general
  /// pass runs.
  unmapped,
}

/// The pattern an exercise belongs to, and why.
class PatternMatch {
  const PatternMatch(this.pattern, this.source);

  final MovementPattern pattern;
  final PatternSource source;

  bool get isSpecific => pattern.isSpecific;

  PatternSpec get spec => PatternSpec.of(pattern);
}

/// Maps the catalogue's exercises to movement patterns.
///
/// The catalogue is 5,620 named exercises and their variants, written by
/// different hands over years, so this reads the name first (the words a lifter
/// would use: "curl", "row", "deadlift"), the trained muscle second, and gives
/// up honestly when neither says anything usable. A wrong pattern is worse than
/// no pattern: the general pass measures the movement without claiming to know
/// which exercise it is.
abstract final class PatternCatalogue {
  /// Words that name a pattern, most specific first.
  ///
  /// Order matters: "leg curl" contains "curl", and a hamstring machine is a
  /// knee movement, not an elbow one; "calf raise" contains "raise", and a calf
  /// raise is an ankle movement. Every rule that could swallow another sits
  /// after the one it would swallow.
  static const List<(MovementPattern, List<String>)> _nameRules = <(MovementPattern, List<String>)>[
    (MovementPattern.calf, <String>[
      'calf raise', 'calf press', 'calf', 'heel raise', 'heel drop', 'donkey calf', 'toe press',
    ]),
    (MovementPattern.carry, <String>[
      'farmer', 'suitcase', 'waiter', 'yoke', 'sled drag', 'sled push', 'sled reverse',
    ]),
    (MovementPattern.lunge, <String>[
      'walking lunge', 'lunge', 'split squat', 'step-up', 'step up', 'stepup', 'bulgarian',
    ]),
    (MovementPattern.rotation, <String>[
      'twist', 'woodchop', 'pallof', 'windmill', 'torso rotation', 'chop', 'halo',
    ]),
    (MovementPattern.core, <String>[
      'crunch', 'sit-up', 'situp', 'sit up', 'leg raise', 'knee raise', 'dead bug',
      'mountain climber', 'v-up', 'bicycle', 'ab wheel', 'rollerout', 'rollout', 'roll-out',
      'flutter', 'scissor', 'toe touch', 'dragon flag', 'hip raise', 'jackknife', 'pike',
      'side bend', 'cocoon', 'elbow-to-knee', 'heel toucher', 'butt-up', 'bridge (on',
    ]),
    (MovementPattern.verticalPull, <String>[
      'pull-up', 'pullup', 'chin-up', 'chinup', 'pulldown', 'pull down', 'lat pull',
      'muscle up', 'upright row',
    ]),
    (MovementPattern.horizontalPull, <String>[
      'row', 'face pull', 'rear delt', 'reverse fly', 'reverse flye', 'inverted', 'bent-over',
    ]),
    (MovementPattern.verticalPush, <String>[
      'shoulder press', 'overhead press', 'military press', 'arnold press', 'push press',
      'jerk', 'handstand', 'z press', 'landmine press', 'strict press', 'bradford', 'skier',
    ]),
    (MovementPattern.benchPress, <String>[
      'bench press', 'floor press', 'chest press', 'chest fly', 'pec deck', 'crossover',
      'cross-over', 'svend', 'incline press', 'decline press', 'hammer press', 'flye', 'fly',
      'pullover',
    ]),
    (MovementPattern.horizontalPush, <String>[
      'push-up', 'push up', 'pushup', 'press-up', 'dip', 'planche', 'body-up',
    ]),
    (MovementPattern.elbowExtension, <String>[
      'triceps extension', 'pushdown', 'skull crusher', 'skullcrusher', 'kickback',
      'overhead extension', 'french press', 'tate press', 'close-grip press', 'close grip press',
    ]),
    // A leg curl and a leg extension are named after the elbow movements and
    // are not elbow movements: both are caught before the curl rule reads them.
    (MovementPattern.hinge, <String>['leg curl', 'hamstring curl', 'nordic curl']),
    (MovementPattern.squat, <String>['leg extension', 'knee extension']),
    (MovementPattern.curl, <String>['curl', 'preacher', 'concentration', 'spider']),
    (MovementPattern.raise, <String>[
      'lateral raise', 'front raise', 'side raise', 'scaption', 'y-raise', 'plate raise',
      'shoulder abduction', 'lateral', 'deltoid rear', 'reverse-grip press',
    ]),
    (MovementPattern.squat, <String>['squat', 'hack', 'sissy', 'pistol', 'sit squat']),
    (MovementPattern.hinge, <String>[
      'deadlift', 'romanian', 'rdl', 'stiff leg', 'good morning', 'hip thrust', 'glute bridge',
      'bridge', 'back extension', 'hyperextension', 'swing', 'pull-through', 'pull through',
      'hip extension', 'glute kick', 'leg curl', 'femoral', 'nordic', 'clean', 'snatch',
      'high pull', 'rack pull', 'lift (on hip)',
    ]),
    (MovementPattern.plyometric, <String>[
      'jump', 'hop', 'burpee', 'bound', 'skip', 'jack', 'leap', 'tuck',
    ]),
  ];

  /// Words that name a position held rather than a rep counted. A plank has no
  /// repetitions, and a report that says "0 reps" about one is wrong.
  static const List<String> _holdWords = <String>[
    'plank', 'side bridge', 'wall sit', 'sit (wall)', 'hold', 'l-sit', 'hollow',
    'boat pose', 'march sit', 'superman', 'isometric', 'bridge (on knees)',
    'bridge (straight arm)', 'pose',
  ];

  /// Categories that describe a stretch, a drill or a position rather than a
  /// movement with reps. These still run through the general pass.
  static const Set<String> _noFormCategories = <String>{
    'stretching', 'mobility', 'yoga', 'isometric',
  };

  /// The muscle a movement trains, when its name says nothing. Ordered by how
  /// unambiguous the muscle is: a bicep exercise is a curl, a "chest" exercise
  /// is a press of some kind.
  static const Map<String, MovementPattern> _targetRules = <String, MovementPattern>{
    'pectorals': MovementPattern.benchPress,
    'chest': MovementPattern.benchPress,
    'triceps': MovementPattern.elbowExtension,
    'biceps': MovementPattern.curl,
    'lats': MovementPattern.horizontalPull,
    'upper back': MovementPattern.horizontalPull,
    'back': MovementPattern.horizontalPull,
    'traps': MovementPattern.horizontalPull,
    'rear delts': MovementPattern.horizontalPull,
    'front delts': MovementPattern.verticalPush,
    'side delts': MovementPattern.raise,
    'delts': MovementPattern.raise,
    'shoulders': MovementPattern.raise,
    'serratus anterior': MovementPattern.horizontalPush,
    'quads': MovementPattern.squat,
    'hamstrings': MovementPattern.hinge,
    'glutes': MovementPattern.hinge,
    'spine': MovementPattern.hinge,
    'calves': MovementPattern.calf,
    'shins': MovementPattern.calf,
    'abs': MovementPattern.core,
    'obliques': MovementPattern.core,
    'waist': MovementPattern.core,
    'hip flexors': MovementPattern.core,
  };

  /// The pattern for one catalogue exercise.
  static PatternMatch classify(ExerciseRef exercise) {
    final name = ' ${exercise.lowerName} ';
    bool has(List<String> words) => words.any(name.contains);

    if (has(_holdWords)) {
      return const PatternMatch(MovementPattern.hold, PatternSource.name);
    }
    if (_noFormCategories.contains(exercise.category.toLowerCase())) {
      return const PatternMatch(MovementPattern.generic, PatternSource.unmapped);
    }
    for (final (pattern, words) in _nameRules) {
      if (has(words)) return PatternMatch(pattern, PatternSource.name);
    }
    final byTarget = _targetRules[exercise.target.toLowerCase()];
    if (byTarget != null) return PatternMatch(byTarget, PatternSource.target);
    return const PatternMatch(MovementPattern.generic, PatternSource.unmapped);
  }

  /// The pattern for a name alone, for a client who typed the exercise or for a
  /// catalogue row that came without its muscles.
  static MovementPattern patternForName(String name) =>
      classify(ExerciseRef(name: name)).pattern;

  /// A catalogue name for a pattern, in the app's language, so a report can say
  /// what it read the movement as.
  static String labelFor(MovementPattern pattern, {required bool arabic}) =>
      PatternSpec.of(pattern).label(arabic);
}
