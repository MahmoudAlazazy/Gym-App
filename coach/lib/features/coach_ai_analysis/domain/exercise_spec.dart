import 'pose.dart';

/// The eight exercises the rules were written for.
///
/// Anything else a client types is not guessed at: the coach picks from these,
/// because a rule written for a squat applied to a deadlift would produce a
/// confident, wrong report.
enum ExerciseKind {
  squat,
  bicepCurl,
  pushUp,
  shoulderPress,
  lateralRaise,
  lunge,
  bentOverRow,
  benchPress,
}

/// Which joint a repetition is counted from, and which way the body moves.
class SignalSpec {
  const SignalSpec({
    required this.joint,
    required this.side,
    required this.decreasesOnEffort,
    required this.label,
  });

  /// `knee`, `elbow`, `shoulderAbduction` or `trunkLean`.
  final String joint;

  /// `left`, `right`, or `both` for a joint measured on each side and averaged.
  final String side;

  /// True when the working half of the rep lowers the angle: a squat's knee
  /// folds, a curl's elbow folds. False when it raises it: a lateral raise's
  /// arm goes up, a bent-over row's elbow folds but the trunk stays put.
  final bool decreasesOnEffort;

  /// A joint name for a report: `knee flexion`, `shoulder abduction`.
  final String label;
}

/// Everything about an exercise that is not a threshold: its name, the view the
/// full rule set needs, the body parts it reads, and the signal a rep is counted
/// from.
///
/// The thresholds themselves live with each exercise's evaluator, next to the
/// comment that says what they mean.
class ExerciseSpec {
  const ExerciseSpec({
    required this.kind,
    required this.id,
    required this.labelEn,
    required this.labelAr,
    required this.preferredView,
    required this.requiredLandmarks,
    required this.signal,
    this.minRangeDegrees = 25,
    this.minRepetitionsForTempo = 2,
  });

  final ExerciseKind kind;
  final String id;
  final String labelEn;
  final String labelAr;

  /// The view the whole rule set was written for. A clip from another view is
  /// still analysed, with the checks that view cannot support reported as
  /// unavailable rather than skipped silently.
  final CameraView preferredView;

  /// The landmarks that have to be visible for the analysis to mean anything.
  final List<int> requiredLandmarks;

  final SignalSpec signal;

  /// Below this much travel the clip has no repetition to count, only a body
  /// standing in frame.
  final double minRangeDegrees;

  final int minRepetitionsForTempo;

  /// A reader's name for the exercise, in the app's language.
  String label(bool arabic) => arabic ? labelAr : labelEn;

  static const List<ExerciseSpec> catalog = <ExerciseSpec>[
    ExerciseSpec(
      kind: ExerciseKind.squat,
      id: 'squat',
      labelEn: 'Squat',
      labelAr: 'سكوات',
      preferredView: CameraView.side,
      requiredLandmarks: <int>[
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.leftHip,
        PoseLandmarkIndex.rightHip,
        PoseLandmarkIndex.leftKnee,
        PoseLandmarkIndex.rightKnee,
        PoseLandmarkIndex.leftAnkle,
        PoseLandmarkIndex.rightAnkle,
      ],
      signal: SignalSpec(
        joint: 'knee',
        side: 'both',
        decreasesOnEffort: true,
        label: 'knee flexion',
      ),
      minRangeDegrees: 30,
    ),
    ExerciseSpec(
      kind: ExerciseKind.bicepCurl,
      id: 'bicep_curl',
      labelEn: 'Bicep curl',
      labelAr: 'باي سبس',
      preferredView: CameraView.side,
      requiredLandmarks: <int>[
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.leftElbow,
        PoseLandmarkIndex.rightElbow,
        PoseLandmarkIndex.leftWrist,
        PoseLandmarkIndex.rightWrist,
      ],
      signal: SignalSpec(
        joint: 'elbow',
        side: 'both',
        decreasesOnEffort: true,
        label: 'elbow flexion',
      ),
      minRangeDegrees: 35,
    ),
    ExerciseSpec(
      kind: ExerciseKind.pushUp,
      id: 'push_up',
      labelEn: 'Push-up',
      labelAr: 'تمرين الضغط',
      preferredView: CameraView.side,
      requiredLandmarks: <int>[
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.leftElbow,
        PoseLandmarkIndex.leftWrist,
        PoseLandmarkIndex.leftHip,
        PoseLandmarkIndex.leftAnkle,
      ],
      signal: SignalSpec(
        joint: 'elbow',
        side: 'both',
        decreasesOnEffort: true,
        label: 'elbow flexion',
      ),
      minRangeDegrees: 25,
    ),
    ExerciseSpec(
      kind: ExerciseKind.shoulderPress,
      id: 'shoulder_press',
      labelEn: 'Shoulder press',
      labelAr: 'ضغط الكتف',
      preferredView: CameraView.front,
      requiredLandmarks: <int>[
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.leftElbow,
        PoseLandmarkIndex.rightElbow,
        PoseLandmarkIndex.leftWrist,
        PoseLandmarkIndex.rightWrist,
      ],
      signal: SignalSpec(
        joint: 'elbow',
        side: 'both',
        decreasesOnEffort: true,
        label: 'elbow flexion',
      ),
      minRangeDegrees: 30,
    ),
    ExerciseSpec(
      kind: ExerciseKind.lateralRaise,
      id: 'lateral_raise',
      labelEn: 'Lateral raise',
      labelAr: 'رفرفة جانبية',
      preferredView: CameraView.front,
      requiredLandmarks: <int>[
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.leftElbow,
        PoseLandmarkIndex.rightElbow,
        PoseLandmarkIndex.leftWrist,
        PoseLandmarkIndex.rightWrist,
      ],
      signal: SignalSpec(
        joint: 'shoulderAbduction',
        side: 'both',
        decreasesOnEffort: false,
        label: 'shoulder abduction',
      ),
      minRangeDegrees: 30,
    ),
    ExerciseSpec(
      kind: ExerciseKind.lunge,
      id: 'lunge',
      labelEn: 'Lunge',
      labelAr: 'لانجز',
      preferredView: CameraView.side,
      requiredLandmarks: <int>[
        PoseLandmarkIndex.leftHip,
        PoseLandmarkIndex.rightHip,
        PoseLandmarkIndex.leftKnee,
        PoseLandmarkIndex.rightKnee,
        PoseLandmarkIndex.leftAnkle,
        PoseLandmarkIndex.rightAnkle,
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.rightShoulder,
      ],
      signal: SignalSpec(
        joint: 'knee',
        side: 'both',
        decreasesOnEffort: true,
        label: 'front knee flexion',
      ),
      minRangeDegrees: 25,
    ),
    ExerciseSpec(
      kind: ExerciseKind.bentOverRow,
      id: 'bent_over_row',
      labelEn: 'Bent-over row',
      labelAr: 'سحب منحني',
      preferredView: CameraView.side,
      requiredLandmarks: <int>[
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.leftElbow,
        PoseLandmarkIndex.rightElbow,
        PoseLandmarkIndex.leftWrist,
        PoseLandmarkIndex.rightWrist,
        PoseLandmarkIndex.leftHip,
        PoseLandmarkIndex.rightHip,
      ],
      signal: SignalSpec(
        joint: 'elbow',
        side: 'both',
        decreasesOnEffort: true,
        label: 'elbow flexion',
      ),
      minRangeDegrees: 30,
    ),
    ExerciseSpec(
      kind: ExerciseKind.benchPress,
      id: 'bench_press',
      labelEn: 'Bench press',
      labelAr: 'بنش برس',
      preferredView: CameraView.side,
      requiredLandmarks: <int>[
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.leftElbow,
        PoseLandmarkIndex.rightElbow,
        PoseLandmarkIndex.leftWrist,
        PoseLandmarkIndex.rightWrist,
      ],
      signal: SignalSpec(
        joint: 'elbow',
        side: 'both',
        decreasesOnEffort: true,
        label: 'elbow flexion',
      ),
      minRangeDegrees: 25,
    ),
  ];

  static ExerciseSpec byKind(ExerciseKind kind) =>
      catalog.firstWhere((spec) => spec.kind == kind);

  static ExerciseSpec? byId(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final spec in catalog) {
      if (spec.id == id) return spec;
    }
    return null;
  }

  /// Reads the exercise name a client typed into the app and returns the rules
  /// that fit it, or null when the name is not one of the eight.
  ///
  /// The client types this field by hand, in Arabic or English, so the match is
  /// on whole words after normalising both sides. A name that matches two
  /// exercises ("press") is treated as no match: the coach picks, and the
  /// analysis does not guess.
  static ExerciseSpec? match(String? raw) {
    if (raw == null) return null;
    final text = normalize(raw);
    if (text.isEmpty) return null;

    // The longest keyword that matches wins: "ضغط الكتف" is a shoulder press
    // even though it contains "ضغط", which alone means a push-up. A tie between
    // two exercises means the name was not specific enough to bet on, so the
    // coach picks instead.
    ExerciseSpec? best;
    var bestLength = 0;
    var tied = false;
    for (final spec in catalog) {
      for (final word in _keywords[spec.kind] ?? const <String>[]) {
        if (!text.contains(word)) continue;
        if (word.length > bestLength) {
          best = spec;
          bestLength = word.length;
          tied = false;
        } else if (word.length == bestLength && best != null && best.kind != spec.kind) {
          tied = true;
        }
      }
    }
    if (best == null || tied) return null;
    return best;
  }

  /// Lowercase, no Arabic diacritics, single spaces, and the Arabic letter forms
  /// that are typed differently on different keyboards folded together.
  static String normalize(String raw) {
    var text = raw.toLowerCase().trim();
    text = text
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'[-_/]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return text;
  }

  static const Map<ExerciseKind, List<String>> _keywords = <ExerciseKind, List<String>>{
    ExerciseKind.benchPress: <String>['bench press', 'bench', 'بنش', 'بنش برس'],
    ExerciseKind.shoulderPress: <String>[
      'shoulder press',
      'overhead press',
      'military press',
      'ضغط الكتف',
      'كتف',
    ],
    ExerciseKind.pushUp: <String>['push up', 'pushup', 'press up', 'ضغط', 'بوش اب'],
    ExerciseKind.lateralRaise: <String>[
      'lateral raise',
      'side raise',
      'رفرفه',
      'رفرفة',
    ],
    ExerciseKind.bentOverRow: <String>[
      'bent over row',
      'barbell row',
      'row',
      'سحب',
      'تجديف',
    ],
    ExerciseKind.bicepCurl: <String>['bicep curl', 'biceps curl', 'curl', 'باي'],
    ExerciseKind.lunge: <String>['lunge', 'lunges', 'لانجز', 'طعن'],
    ExerciseKind.squat: <String>['squat', 'سكوات', 'قرفصا', 'قرفصاء'],
  };
}
