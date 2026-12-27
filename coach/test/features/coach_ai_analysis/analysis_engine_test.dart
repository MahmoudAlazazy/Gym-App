import 'dart:math' as math;

import 'package:fit_club_coach/features/coach_ai_analysis/domain/analysis_report.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/analysis_report_json.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/coach_review.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/engines/analysis_engine.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/engines/movement_analysis.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/engines/pose_series.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/exercise_spec.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/pose.dart';
import 'package:flutter_test/flutter_test.dart';

/// A body in a side-on view, posed from a knee angle.
///
/// The geometry is the point: the knee is fixed and the ankle swings around it,
/// so a frame built at 90 degrees really is a 90-degree knee. A test that only
/// checked "some number came out" would pass on a model that reads the wrong
/// landmarks.
PoseFrame squatFrame({
  required int timestampMs,
  required double kneeAngle,
  double trunkLeanDegrees = 5,
  double visibility = 0.95,
  double minKneeVisibility = 0.95,
}) {
  const hip = (0.50, 0.30);
  const knee = (0.50, 0.55);
  final radians = kneeAngle * math.pi / 180;
  // x is in fractions of the frame's width and y of its height, so a joint at
  // the same pixel distance is a different number in each. The fixture divides
  // x by the aspect ratio, which is exactly what the calculator multiplies back.
  const aspect = 720 / 1280;
  final ankle = (
    knee.$1 + 0.25 * math.sin(radians) / aspect,
    knee.$2 - 0.25 * math.cos(radians),
  );
  final lean = trunkLeanDegrees * math.pi / 180;
  final shoulder = (
    hip.$1 + 0.28 * math.sin(lean),
    hip.$2 - 0.28 * math.cos(lean),
  );

  PoseLandmark point((double, double) p, {double? visibilityOverride}) => PoseLandmark(
        x: p.$1,
        y: p.$2,
        z: 0,
        visibility: visibilityOverride ?? visibility,
        presence: 0.95,
      );

  final landmarks = List<PoseLandmark>.filled(
    PoseLandmarkIndex.count,
    const PoseLandmark(x: 0.5, y: 0.5, z: 0, visibility: 0.1, presence: 0.1),
  );
  void set(int index, PoseLandmark landmark) => landmarks[index] = landmark;

  // Both sides share the same pose, a few pixels apart: a side view.
  set(PoseLandmarkIndex.leftShoulder, point((shoulder.$1 - 0.01, shoulder.$2)));
  set(PoseLandmarkIndex.rightShoulder, point((shoulder.$1 + 0.01, shoulder.$2)));
  set(PoseLandmarkIndex.leftHip, point((hip.$1 - 0.01, hip.$2)));
  set(PoseLandmarkIndex.rightHip, point((hip.$1 + 0.01, hip.$2)));
  set(
    PoseLandmarkIndex.leftKnee,
    point(knee, visibilityOverride: minKneeVisibility),
  );
  set(
    PoseLandmarkIndex.rightKnee,
    point(knee, visibilityOverride: minKneeVisibility),
  );
  set(PoseLandmarkIndex.leftAnkle, point(ankle));
  set(PoseLandmarkIndex.rightAnkle, point(ankle));
  set(PoseLandmarkIndex.leftHeel, point((ankle.$1 - 0.02, ankle.$2 + 0.02)));
  set(PoseLandmarkIndex.rightHeel, point((ankle.$1 - 0.02, ankle.$2 + 0.02)));
  set(PoseLandmarkIndex.leftFootIndex, point((ankle.$1 + 0.06, ankle.$2 + 0.02)));
  set(PoseLandmarkIndex.rightFootIndex, point((ankle.$1 + 0.06, ankle.$2 + 0.02)));
  set(PoseLandmarkIndex.nose, point((shoulder.$1, shoulder.$2 - 0.08)));
  set(PoseLandmarkIndex.leftElbow, point((shoulder.$1 + 0.02, shoulder.$2 + 0.12)));
  set(PoseLandmarkIndex.rightElbow, point((shoulder.$1 + 0.03, shoulder.$2 + 0.12)));
  set(PoseLandmarkIndex.leftWrist, point((shoulder.$1 + 0.02, shoulder.$2 + 0.22)));
  set(PoseLandmarkIndex.rightWrist, point((shoulder.$1 + 0.03, shoulder.$2 + 0.22)));

  return PoseFrame(
    timestampMs: timestampMs,
    imageWidth: 720,
    imageHeight: 1280,
    landmarks: landmarks,
  );
}

/// A set of squats: down to [depth], back up, [reps] times.
List<PoseFrame> squatSet({
  int reps = 3,
  double top = 172,
  double depth = 90,
  int repDurationMs = 2000,
  int sampleStepMs = 250,
  double trunkLeanDegrees = 5,
}) {
  final frames = <PoseFrame>[];
  var timestamp = 0;
  for (var rep = 0; rep < reps; rep++) {
    final steps = repDurationMs ~/ sampleStepMs;
    for (var step = 0; step <= steps; step++) {
      final t = step / steps;
      // Down for the first half, up for the second, smoothly.
      final phase = t <= 0.5 ? t * 2 : (1 - t) * 2;
      final angle = top + (depth - top) * phase;
      frames.add(squatFrame(
        timestampMs: timestamp,
        kneeAngle: angle,
        trunkLeanDegrees: trunkLeanDegrees,
      ));
      timestamp += sampleStepMs;
    }
  }
  return frames;
}

PoseSequence sequenceOf(List<PoseFrame> frames, {int? sampled}) => PoseSequence(
      frames: frames,
      clipDuration: Duration(milliseconds: frames.isEmpty ? 0 : frames.last.timestampMs),
      sampledFrames: sampled ?? frames.length,
    );

void main() {
  const engine = ExerciseAnalysisEngine();
  final squat = ExerciseSpec.byKind(ExerciseKind.squat);

  group('geometry', () {
    test('a straight limb is 180 degrees and a right angle is 90', () {
      const a = PoseLandmark(x: 0.5, y: 0.2, z: 0);
      const vertex = PoseLandmark(x: 0.5, y: 0.5, z: 0);
      const straight = PoseLandmark(x: 0.5, y: 0.8, z: 0);
      const square = PoseLandmark(x: 0.8, y: 0.5, z: 0);

      expect(PoseGeometry.angleAt2d(a, vertex, straight, 1), closeTo(180, 0.001));
      expect(PoseGeometry.angleAt2d(a, vertex, square, 1), closeTo(90, 0.001));
    });

    test('the aspect ratio is corrected before an angle is measured', () {
      // The same right angle in a 2:1 frame: without correcting x, the angle
      // reads as 63 degrees and every rule built on it is wrong.
      const a = PoseLandmark(x: 0.5, y: 0.2, z: 0);
      const vertex = PoseLandmark(x: 0.5, y: 0.5, z: 0);
      const square = PoseLandmark(x: 0.65, y: 0.5, z: 0);
      expect(PoseGeometry.angleAt2d(a, vertex, square, 2), closeTo(90, 0.001));
    });

    test('the knee angle is read from the right three points', () {
      final frame = squatFrame(timestampMs: 0, kneeAngle: 90);
      final series = JointAngleCalculator.knee([frame], 'left');
      expect(series.usable, isNotEmpty);
      expect(series.usable.first.degrees, closeTo(90, 1.5));
    });
  });

  group('smoothing', () {
    test('jitter is damped and a real turn survives', () {
      final jittery = <PoseFrame>[
        for (var i = 0; i < 20; i++)
          squatFrame(
            timestampMs: i * 250,
            kneeAngle: 90 + (i.isEven ? 2 : -2),
          ),
      ];
      final smoothed = const LandmarkSequenceProcessor().process(jittery);
      final series = JointAngleCalculator.knee(smoothed, 'left');
      final spread = series.usable.map((s) => s.degrees).reduce(math.max) -
          series.usable.map((s) => s.degrees).reduce(math.min);
      expect(spread, lessThan(6));
    });

    test('a short gap is bridged and a long one is not', () {
      final frames = <PoseFrame>[
        squatFrame(timestampMs: 0, kneeAngle: 120),
        squatFrame(timestampMs: 250, kneeAngle: 120, minKneeVisibility: 0.1),
        squatFrame(timestampMs: 500, kneeAngle: 120),
      ];
      final smoothed = const LandmarkSequenceProcessor().process(frames);
      expect(smoothed[1].at(PoseLandmarkIndex.leftKnee)!.visibility, greaterThan(0.5));

      final longGap = <PoseFrame>[
        squatFrame(timestampMs: 0, kneeAngle: 120),
        for (var i = 1; i <= 8; i++)
          squatFrame(timestampMs: i * 250, kneeAngle: 120, minKneeVisibility: 0.1),
        squatFrame(timestampMs: 2250, kneeAngle: 120),
      ];
      final processed = const LandmarkSequenceProcessor().process(longGap);
      expect(processed[4].at(PoseLandmarkIndex.leftKnee)!.visibility, lessThan(0.5));
    });
  });

  group('repetitions', () {
    test('three squats are counted as three', () {
      final report = engine.analyse(
        sequence: sequenceOf(squatSet(reps: 3)),
        spec: squat,
        formCheckId: 'clip-1',
        exerciseLabel: 'سكوات',
        now: DateTime(2026, 12, 20),
      );
      expect(report.status, AnalysisStatus.completed);
      expect(report.repetitionCount, 3);
      expect(report.poseFrames, greaterThan(10));
      expect(report.issues.map((i) => i.code), isNot(contains('squat_shallow_depth')));
    });

    test('a shallow rep is reported at the moment it turned', () {
      final report = engine.analyse(
        sequence: sequenceOf(squatSet(reps: 2, depth: 118)),
        spec: squat,
        formCheckId: 'clip-2',
        exerciseLabel: 'سكوات',
        now: DateTime(2026, 12, 20),
      );
      final shallow = report.issues.where((issue) => issue.code == 'squat_shallow_depth');
      expect(shallow, hasLength(1));
      expect(shallow.first.measured, closeTo(118, 6));
      expect(shallow.first.timestampMs, greaterThan(0));
      expect(shallow.first.repetition, isNotNull);
    });

    test('a body that never moves is not counted as reps', () {
      final still = <PoseFrame>[
        for (var i = 0; i < 20; i++) squatFrame(timestampMs: i * 250, kneeAngle: 165),
      ];
      final report = engine.analyse(
        sequence: sequenceOf(still),
        spec: squat,
        formCheckId: 'clip-3',
        exerciseLabel: 'سكوات',
        now: DateTime(2026, 12, 20),
      );
      expect(report.repetitionCount, 0);
      expect(report.limitations.map((l) => l.code), contains('no_repetition_detected'));
      expect(report.issues, isEmpty);
    });

    test('tempo and its consistency come from the reps themselves', () {
      final movement = const MovementPhaseDetector().analyse(
        signal: JointAngleCalculator.knee(
          const LandmarkSequenceProcessor().process(squatSet(reps: 3)),
          'left',
        ),
        decreasesOnEffort: true,
        minRange: 30,
      );
      expect(movement.repetitions, hasLength(3));
      expect(movement.tempo.meanRepMs, greaterThan(1000));
      expect(movement.tempo.consistency, isNotNull);
      expect(movement.tempo.consistency!, greaterThan(0.8));
    });
  });

  group('limitations', () {
    test('a clip with almost no pose blocks the analysis instead of guessing', () {
      final frames = <PoseFrame>[
        PoseFrame.empty,
        PoseFrame.empty,
        squatFrame(timestampMs: 500, kneeAngle: 100),
        PoseFrame.empty,
        PoseFrame.empty,
        PoseFrame.empty,
      ];
      final report = engine.analyse(
        sequence: sequenceOf(frames),
        spec: squat,
        formCheckId: 'clip-4',
        exerciseLabel: 'سكوات',
        now: DateTime(2026, 12, 20),
      );
      expect(report.limitations.any((l) => l.blocksAnalysis), isTrue);
      expect(report.issues, isEmpty);
    });

    test('the view is estimated from the shoulder line', () {
      final side = engine.analyse(
        sequence: sequenceOf(squatSet(reps: 1)),
        spec: squat,
        formCheckId: 'clip-5',
        exerciseLabel: 'سكوات',
        now: DateTime(2026, 12, 20),
      );
      expect(side.view.view, CameraView.side);
    });

    test('a bench press says the bar was not observed', () {
      final report = engine.analyse(
        sequence: sequenceOf(squatSet(reps: 2)),
        spec: ExerciseSpec.byKind(ExerciseKind.benchPress),
        formCheckId: 'clip-6',
        exerciseLabel: 'بنش',
        now: DateTime(2026, 12, 20),
      );
      expect(
        report.limitations.map((l) => l.code),
        contains('bench_bar_not_observed'),
      );
    });
  });

  group('exercise matching', () {
    test('reads the names a client types', () {
      expect(ExerciseSpec.match('Squat')?.kind, ExerciseKind.squat);
      expect(ExerciseSpec.match('سكوات')?.kind, ExerciseKind.squat);
      expect(ExerciseSpec.match('biceps curl')?.kind, ExerciseKind.bicepCurl);
      expect(ExerciseSpec.match('ضغط الكتف')?.kind, ExerciseKind.shoulderPress);
      expect(ExerciseSpec.match('Bench Press')?.kind, ExerciseKind.benchPress);
      expect(ExerciseSpec.match('رفرفة جانبية')?.kind, ExerciseKind.lateralRaise);
    });

    test('a name it cannot place is left for the coach', () {
      expect(ExerciseSpec.match('deadlift'), isNull);
      expect(ExerciseSpec.match(''), isNull);
      expect(ExerciseSpec.match(null), isNull);
    });
  });

  group('report storage', () {
    test('a report survives a round trip through JSON', () {
      final report = engine.analyse(
        sequence: sequenceOf(squatSet(reps: 2, depth: 118)),
        spec: squat,
        formCheckId: 'clip-7',
        exerciseLabel: 'سكوات',
        now: DateTime(2026, 12, 20, 4, 30),
      );
      final restored = analysisReportFromJson('clip-7', report.toJson());
      expect(restored.repetitionCount, report.repetitionCount);
      expect(restored.issues.first.code, report.issues.first.code);
      expect(restored.confidence, closeTo(report.confidence, 0.05));
      expect(restored.view.view, report.view.view);
      expect(restored.tempo.meanRepMs, report.tempo.meanRepMs);
    });
  });

  group('coach review', () {
    final issues = <FormIssue>[
      const FormIssue(
        code: 'squat_shallow_depth',
        severity: IssueSeverity.moderate,
        confidence: 0.8,
        timestampMs: 1200,
      ),
      const FormIssue(
        code: 'squat_forward_lean',
        severity: IssueSeverity.note,
        confidence: 0.7,
        timestampMs: 3000,
      ),
    ];

    test('only what he accepted reaches the client', () {
      final review = const CoachReview(formCheckId: 'clip-8')
          .decide('squat_shallow_depth', FindingDecision.accepted)
          .decide('squat_forward_lean', FindingDecision.rejected);
      final message = review.approvedFeedback(
        issues,
        line: (issue) => 'LINE ${issue.code}',
        stamp: (ms) => '@${ms ~/ 1000}s',
      );
      expect(message, contains('LINE squat_shallow_depth'));
      expect(message, isNot(contains('squat_forward_lean')));
    });

    test('his wording wins over the rule\'s', () {
      final review = const CoachReview(formCheckId: 'clip-9')
          .decide('squat_shallow_depth', FindingDecision.accepted)
          .edit('squat_shallow_depth', 'انزل أعمق شوية');
      final message = review.approvedFeedback(
        issues,
        line: (issue) => 'LINE ${issue.code}',
        stamp: (ms) => '@${ms ~/ 1000}s',
      );
      expect(message, contains('انزل أعمق شوية'));
      expect(message, isNot(contains('LINE squat_shallow_depth')));
    });

    test('nothing kept and nothing written is not a message', () {
      final review = const CoachReview(formCheckId: 'clip-10')
          .decide('squat_shallow_depth', FindingDecision.rejected);
      expect(
        review.approvedFeedback(issues, line: (issue) => 'x', stamp: (ms) => 'y'),
        isNull,
      );
    });

    test('a mark is kept with its own timestamp', () {
      final review = const CoachReview(formCheckId: 'clip-11')
          .addMark(const TimestampMark(timestampMs: 5000, note: 'شوف الركبة هنا'));
      final message = review.approvedFeedback(
        issues,
        line: (issue) => 'x',
        stamp: (ms) => '@${ms ~/ 1000}s',
      );
      expect(message, contains('شوف الركبة هنا'));
      expect(message, contains('@5s'));
    });
  });
}
