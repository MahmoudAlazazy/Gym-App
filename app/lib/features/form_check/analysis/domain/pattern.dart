import 'pose.dart';

/// The movement patterns the rules are written for.
///
/// A pattern, not an exercise: a barbell squat, a hack squat, a goblet squat and
/// a sissy squat are one pattern with one set of rules, because what the body
/// has to do is the same. Exercises the catalogue names but this build cannot
/// place in a pattern still run, through [generic], which measures the movement
/// and says general things about it instead of exercise-specific ones.
enum MovementPattern {
  squat,
  lunge,
  hinge,
  horizontalPush,
  benchPress,
  verticalPush,
  horizontalPull,
  verticalPull,
  curl,
  raise,
  core,
  calf,
  carry,
  rotation,
  elbowExtension,
  plyometric,
  hold,

  /// The pass for anything the catalogue names that no pattern covers: reps,
  /// joint angles, alignment and tempo are measured, and every finding is
  /// labelled general.
  generic;

  /// True for a pattern whose rules were written for this kind of movement.
  bool get isSpecific => this != MovementPattern.generic;
}

/// Which joint a repetition is counted from, and which way the body moves.
class SignalSpec {
  const SignalSpec({
    required this.joint,
    required this.side,
    required this.decreasesOnEffort,
    required this.label,
  });

  /// `knee`, `elbow`, `hip`, `shoulderAbduction`, `ankle` or `trunk`.
  final String joint;

  /// `left`, `right`, or `both` for a joint measured on each side and averaged.
  final String side;

  /// True when the working half of the rep lowers the angle: a squat's knee
  /// folds, a curl's elbow folds. False when it raises it: a lateral raise's arm
  /// goes up, a calf raise points the foot down.
  final bool decreasesOnEffort;

  /// A joint name for a report: `knee flexion`, `shoulder abduction`.
  final String label;
}

/// Everything about a pattern that is not a threshold: its name, the view the
/// full rule set needs, the body parts it reads, and the signal a rep is counted
/// from.
///
/// The thresholds live with each pattern's evaluator, next to the comment that
/// says what they mean.
class PatternSpec {
  const PatternSpec({
    required this.pattern,
    required this.id,
    required this.labelEn,
    required this.labelAr,
    required this.preferredView,
    required this.requiredLandmarks,
    required this.signal,
    this.minRangeDegrees = 25,
    this.minRepetitionsForTempo = 2,
  });

  final MovementPattern pattern;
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

  /// A reader's name for the pattern, in the app's language.
  String label(bool arabic) => arabic ? labelAr : labelEn;

  static const List<int> _armsAndTorso = <int>[
    PoseLandmarkIndex.leftShoulder,
    PoseLandmarkIndex.rightShoulder,
    PoseLandmarkIndex.leftElbow,
    PoseLandmarkIndex.rightElbow,
    PoseLandmarkIndex.leftWrist,
    PoseLandmarkIndex.rightWrist,
  ];

  static const List<int> _legsAndTorso = <int>[
    PoseLandmarkIndex.leftShoulder,
    PoseLandmarkIndex.rightShoulder,
    PoseLandmarkIndex.leftHip,
    PoseLandmarkIndex.rightHip,
    PoseLandmarkIndex.leftKnee,
    PoseLandmarkIndex.rightKnee,
    PoseLandmarkIndex.leftAnkle,
    PoseLandmarkIndex.rightAnkle,
  ];

  static const List<int> _fullBody = <int>[
    PoseLandmarkIndex.leftShoulder,
    PoseLandmarkIndex.rightShoulder,
    PoseLandmarkIndex.leftElbow,
    PoseLandmarkIndex.rightElbow,
    PoseLandmarkIndex.leftWrist,
    PoseLandmarkIndex.rightWrist,
    PoseLandmarkIndex.leftHip,
    PoseLandmarkIndex.rightHip,
    PoseLandmarkIndex.leftKnee,
    PoseLandmarkIndex.rightKnee,
    PoseLandmarkIndex.leftAnkle,
    PoseLandmarkIndex.rightAnkle,
  ];

  /// The pattern a movement belongs to, with the rules that go with it.
  static PatternSpec of(MovementPattern pattern) => _byPattern[pattern] ?? generic;

  static final Map<MovementPattern, PatternSpec> _byPattern = <MovementPattern, PatternSpec>{
    for (final spec in catalog) spec.pattern: spec,
  };

  static const List<PatternSpec> catalog = <PatternSpec>[
    PatternSpec(
      pattern: MovementPattern.squat,
      id: 'squat',
      labelEn: 'Squat',
      labelAr: 'سكوات',
      preferredView: CameraView.side,
      requiredLandmarks: _legsAndTorso,
      signal: SignalSpec(joint: 'knee', side: 'both', decreasesOnEffort: true, label: 'knee flexion'),
      minRangeDegrees: 30,
    ),
    PatternSpec(
      pattern: MovementPattern.lunge,
      id: 'lunge',
      labelEn: 'Lunge',
      labelAr: 'طعن',
      preferredView: CameraView.side,
      requiredLandmarks: _legsAndTorso,
      signal: SignalSpec(joint: 'knee', side: 'both', decreasesOnEffort: true, label: 'knee flexion'),
      minRangeDegrees: 30,
    ),
    PatternSpec(
      pattern: MovementPattern.hinge,
      id: 'hinge',
      labelEn: 'Hinge',
      labelAr: 'ثني من الوسط',
      preferredView: CameraView.side,
      requiredLandmarks: _legsAndTorso,
      signal: SignalSpec(joint: 'hip', side: 'both', decreasesOnEffort: true, label: 'hip flexion'),
      minRangeDegrees: 25,
    ),
    PatternSpec(
      pattern: MovementPattern.horizontalPush,
      id: 'horizontal_push',
      labelEn: 'Horizontal push',
      labelAr: 'دفع أفقي',
      preferredView: CameraView.side,
      requiredLandmarks: _armsAndTorso,
      signal: SignalSpec(joint: 'elbow', side: 'both', decreasesOnEffort: true, label: 'elbow flexion'),
      minRangeDegrees: 30,
    ),
    PatternSpec(
      pattern: MovementPattern.benchPress,
      id: 'bench_press',
      labelEn: 'Bench press',
      labelAr: 'بنش برس',
      preferredView: CameraView.side,
      requiredLandmarks: _armsAndTorso,
      signal: SignalSpec(joint: 'elbow', side: 'both', decreasesOnEffort: true, label: 'elbow flexion'),
      minRangeDegrees: 30,
    ),
    PatternSpec(
      pattern: MovementPattern.verticalPush,
      id: 'vertical_push',
      labelEn: 'Overhead press',
      labelAr: 'ضغط من فوق',
      preferredView: CameraView.side,
      requiredLandmarks: _armsAndTorso,
      signal: SignalSpec(joint: 'elbow', side: 'both', decreasesOnEffort: true, label: 'elbow flexion'),
      minRangeDegrees: 40,
    ),
    PatternSpec(
      pattern: MovementPattern.horizontalPull,
      id: 'horizontal_pull',
      labelEn: 'Row',
      labelAr: 'سحب أفقي',
      preferredView: CameraView.side,
      requiredLandmarks: _armsAndTorso,
      signal: SignalSpec(joint: 'elbow', side: 'both', decreasesOnEffort: true, label: 'elbow flexion'),
      minRangeDegrees: 30,
    ),
    PatternSpec(
      pattern: MovementPattern.verticalPull,
      id: 'vertical_pull',
      labelEn: 'Pull-down',
      labelAr: 'سحب من فوق',
      preferredView: CameraView.front,
      requiredLandmarks: _armsAndTorso,
      signal: SignalSpec(joint: 'elbow', side: 'both', decreasesOnEffort: true, label: 'elbow flexion'),
      minRangeDegrees: 40,
    ),
    PatternSpec(
      pattern: MovementPattern.curl,
      id: 'curl',
      labelEn: 'Curl',
      labelAr: 'باي سبس',
      preferredView: CameraView.side,
      requiredLandmarks: _armsAndTorso,
      signal: SignalSpec(joint: 'elbow', side: 'both', decreasesOnEffort: true, label: 'elbow flexion'),
      minRangeDegrees: 35,
    ),
    PatternSpec(
      pattern: MovementPattern.raise,
      id: 'raise',
      labelEn: 'Raise',
      labelAr: 'رفع بالذراع',
      preferredView: CameraView.front,
      requiredLandmarks: _armsAndTorso,
      signal: SignalSpec(joint: 'shoulderAbduction', side: 'both', decreasesOnEffort: false, label: 'shoulder abduction'),
      minRangeDegrees: 30,
    ),
    PatternSpec(
      pattern: MovementPattern.core,
      id: 'core',
      labelEn: 'Core',
      labelAr: 'بطن',
      preferredView: CameraView.side,
      requiredLandmarks: _legsAndTorso,
      signal: SignalSpec(joint: 'hip', side: 'both', decreasesOnEffort: true, label: 'hip flexion'),
      minRangeDegrees: 20,
    ),
    PatternSpec(
      pattern: MovementPattern.calf,
      id: 'calf',
      labelEn: 'Calf raise',
      labelAr: 'رفع السمانة',
      preferredView: CameraView.side,
      requiredLandmarks: _legsAndTorso,
      signal: SignalSpec(joint: 'ankle', side: 'both', decreasesOnEffort: false, label: 'ankle plantarflexion'),
      minRangeDegrees: 15,
    ),
    PatternSpec(
      pattern: MovementPattern.carry,
      id: 'carry',
      labelEn: 'Carry',
      labelAr: 'حمل',
      preferredView: CameraView.side,
      requiredLandmarks: _fullBody,
      signal: SignalSpec(joint: 'knee', side: 'both', decreasesOnEffort: true, label: 'knee flexion'),
      minRangeDegrees: 12,
    ),
    PatternSpec(
      pattern: MovementPattern.rotation,
      id: 'rotation',
      labelEn: 'Rotation',
      labelAr: 'لف الجذع',
      preferredView: CameraView.front,
      requiredLandmarks: _fullBody,
      signal: SignalSpec(joint: 'shoulderAbduction', side: 'both', decreasesOnEffort: false, label: 'arm travel'),
      minRangeDegrees: 20,
    ),
    PatternSpec(
      pattern: MovementPattern.elbowExtension,
      id: 'elbow_extension',
      labelEn: 'Triceps',
      labelAr: 'تراي سبس',
      preferredView: CameraView.side,
      requiredLandmarks: _armsAndTorso,
      signal: SignalSpec(joint: 'elbow', side: 'both', decreasesOnEffort: true, label: 'elbow flexion'),
      minRangeDegrees: 35,
    ),
    PatternSpec(
      pattern: MovementPattern.plyometric,
      id: 'plyometric',
      labelEn: 'Jump',
      labelAr: 'نط',
      preferredView: CameraView.side,
      requiredLandmarks: _legsAndTorso,
      signal: SignalSpec(joint: 'knee', side: 'both', decreasesOnEffort: true, label: 'knee flexion'),
      minRangeDegrees: 20,
    ),
    PatternSpec(
      pattern: MovementPattern.hold,
      id: 'hold',
      labelEn: 'Hold',
      labelAr: 'ثبات',
      preferredView: CameraView.side,
      requiredLandmarks: _fullBody,
      signal: SignalSpec(joint: 'trunk', side: 'both', decreasesOnEffort: false, label: 'torso lean'),
      minRangeDegrees: 360,
      minRepetitionsForTempo: 99,
    ),
    PatternSpec(
      pattern: MovementPattern.generic,
      id: 'generic',
      labelEn: 'General movement',
      labelAr: 'حركة عامة',
      preferredView: CameraView.side,
      requiredLandmarks: _fullBody,
      signal: SignalSpec(joint: 'knee', side: 'both', decreasesOnEffort: true, label: 'joint travel'),
      minRangeDegrees: 20,
    ),
  ];

  static const PatternSpec generic = PatternSpec(
    pattern: MovementPattern.generic,
    id: 'generic',
    labelEn: 'General movement',
    labelAr: 'حركة عامة',
    preferredView: CameraView.side,
    requiredLandmarks: _fullBody,
    signal: SignalSpec(joint: 'knee', side: 'both', decreasesOnEffort: true, label: 'joint travel'),
    minRangeDegrees: 20,
  );
}
