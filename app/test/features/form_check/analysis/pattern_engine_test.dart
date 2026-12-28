import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/form_check/analysis/domain/analysis_report.dart';
import 'package:gym_app/features/form_check/analysis/domain/engines/pattern_engine.dart';
import 'package:gym_app/features/form_check/analysis/domain/pattern.dart';
import 'package:gym_app/features/form_check/analysis/data/analysis_report_json.dart';
import 'package:gym_app/features/form_check/analysis/domain/pose.dart';

/// A side-on body in a 720x1280 frame, with the given knee angle and torso
/// lean. Built from real vectors and then normalised, so the joint angles the
/// engine measures are the ones asked for.
PoseFrame bodyAt(int timestampMs, {double knee = 170, double lean = 0}) {
  const width = 720.0;
  const height = 1280.0;
  const thighPx = 220.0;
  const shankPx = 230.0;
  const torsoPx = 210.0;
  const kneeX = 360.0;
  const kneeY = 700.0;
  final hip = (x: kneeX, y: kneeY - thighPx);
  final shank = (180 - knee) * math.pi / 180;
  final ankle = (
    x: kneeX + shankPx * math.sin(shank),
    y: kneeY + shankPx * math.cos(shank),
  );
  final torso = lean * math.pi / 180;
  final shoulder = (
    x: hip.x + torsoPx * math.sin(torso),
    y: hip.y - torsoPx * math.cos(torso),
  );
  double nx(double px) => (px / width).clamp(0.0, 1.0);
  double ny(double px) => (px / height).clamp(0.0, 1.0);
  final landmarks = List<PoseLandmark>.filled(
    PoseLandmarkIndex.count,
    const PoseLandmark(x: 0.5, y: 0.5, z: 0, visibility: 0.95, presence: 0.95),
  );
  void set(int index, double x, double y) => landmarks[index] = PoseLandmark(
      x: nx(x), y: ny(y), z: 0, visibility: 0.95, presence: 0.95);
  set(PoseLandmarkIndex.leftShoulder, shoulder.x - 6, shoulder.y);
  set(PoseLandmarkIndex.rightShoulder, shoulder.x + 6, shoulder.y);
  set(PoseLandmarkIndex.leftHip, hip.x - 6, hip.y);
  set(PoseLandmarkIndex.rightHip, hip.x + 6, hip.y);
  set(PoseLandmarkIndex.leftKnee, kneeX - 4, kneeY);
  set(PoseLandmarkIndex.rightKnee, kneeX + 4, kneeY);
  set(PoseLandmarkIndex.leftAnkle, ankle.x, ankle.y);
  set(PoseLandmarkIndex.rightAnkle, ankle.x, ankle.y);
  set(PoseLandmarkIndex.leftHeel, ankle.x - 12, ankle.y + 10);
  set(PoseLandmarkIndex.rightHeel, ankle.x - 12, ankle.y + 10);
  set(PoseLandmarkIndex.leftFootIndex, ankle.x + 40, ankle.y + 12);
  set(PoseLandmarkIndex.rightFootIndex, ankle.x + 40, ankle.y + 12);
  return PoseFrame(
    timestampMs: timestampMs,
    imageWidth: 720,
    imageHeight: 1280,
    landmarks: landmarks,
  );
}

/// A set of [reps] squat-like reps between [top] and [bottom] degrees of knee
/// flexion, one every 2 seconds.
List<PoseFrame> squatSet({
  int reps = 3,
  double top = 172,
  double bottom = 85,
  int everyMs = 250,
}) {
  final frames = <PoseFrame>[];
  var t = 0;
  for (var rep = 0; rep < reps; rep++) {
    for (var step = 0; step <= 8; step++) {
      final progress = step / 8;
      final angle = top - (top - bottom) * math.sin(progress * math.pi);
      frames.add(bodyAt(t, knee: angle));
      t += everyMs;
    }
  }
  return frames;
}

PoseSequence sequenceOf(List<PoseFrame> frames, {Duration? duration}) => PoseSequence(
      frames: frames,
      clipDuration: duration ??
          Duration(milliseconds: frames.isEmpty ? 0 : frames.last.timestampMs + 250),
      sampledFrames: frames.length,
      sourceWidth: 720,
      sourceHeight: 1280,
      frameRate: 4,
    );

AnalysisReport analyse(
  List<PoseFrame> frames,
  MovementPattern pattern, {
  String? failureReason,
}) =>
    const PatternAnalysisEngine().analyse(
      sequence: sequenceOf(frames),
      spec: PatternSpec.of(pattern),
      formCheckId: 'check-1',
      exerciseLabel: 'test movement',
      now: DateTime.utc(2026, 12, 28, 12),
      failureReason: failureReason,
    );

void main() {
  group('every pattern has rules', () {
    test('no pattern is left without an evaluator', () {
      for (final pattern in MovementPattern.values) {
        final report = analyse(squatSet(reps: 2), pattern);
        expect(report.status, AnalysisStatus.completed, reason: pattern.name);
        expect(report.pattern, pattern.name);
      }
    });
  });

  group('squat', () {
    test('counts the reps and reads the depth', () {
      final report = analyse(squatSet(reps: 3, bottom: 85), MovementPattern.squat);
      expect(report.hasPose, isTrue);
      expect(report.repetitionCount, greaterThanOrEqualTo(2));
      expect(report.positives, contains('squat_depth_reached'));
      expect(report.issues.map((issue) => issue.code), isNot(contains('squat_shallow_depth')));
    });

    test('says so when the depth is cut short', () {
      final report = analyse(squatSet(reps: 3, bottom: 115), MovementPattern.squat);
      expect(report.issues.map((issue) => issue.code), contains('squat_shallow_depth'));
      final issue = report.issues.firstWhere((issue) => issue.code == 'squat_shallow_depth');
      expect(issue.measured, isNotNull);
      expect(issue.threshold, isNotNull);
      expect(issue.timestampMs, greaterThan(0));
    });

    test('a clip with no body says the analysis could not run', () {
      final report = analyse(const <PoseFrame>[], MovementPattern.squat);
      expect(report.status, AnalysisStatus.failed);
      expect(report.failureReason, 'no_frames');
    });
  });

  group('the general pass', () {
    test('labels itself general and still measures the movement', () {
      final report = analyse(squatSet(reps: 3), MovementPattern.generic);
      expect(report.isGeneral, isTrue);
      expect(report.limitations.map((l) => l.code), contains('general_pass'));
      expect(report.repetitionCount, greaterThanOrEqualTo(2));
      expect(report.poseFrames, greaterThan(0));
    });

    test('never claims a pattern-specific finding', () {
      final report = analyse(squatSet(reps: 3), MovementPattern.generic);
      expect(report.issues.map((issue) => issue.code), isNot(contains('squat_shallow_depth')));
      expect(report.issues.map((issue) => issue.code), isNot(contains('squat_heel_lift')));
    });
  });

  group('hold', () {
    test('a still body is a hold, not a missing repetition', () {
      final frames = [
        for (var t = 0; t < 12000; t += 250) bodyAt(t, knee: 168),
      ];
      final report = analyse(frames, MovementPattern.hold);
      expect(report.limitations.map((l) => l.code),
          isNot(contains('no_repetition_detected')));
      expect(report.positives, contains('hold_steady'));
      expect(report.repetitionCount, 0);
    });

    test('a short hold is called short', () {
      final frames = [for (var t = 0; t < 4000; t += 250) bodyAt(t, knee: 168)];
      final report = analyse(frames, MovementPattern.hold);
      expect(report.issues.map((issue) => issue.code), contains('hold_short'));
    });
  });

  group('hinge', () {
    test('measures the hip and reports the torso it saw', () {
      final report = analyse(squatSet(reps: 3, bottom: 95), MovementPattern.hinge);
      expect(report.pattern, 'hinge');
      expect(report.angles.map((angle) => angle.joint), contains('hip'));
    });
  });

  group('the report travels as JSON', () {
    test('and comes back the same', () {
      final report = analyse(squatSet(reps: 3), MovementPattern.squat);
      final json = report.toJson();
      final back = analysisReportFromJson(report.formCheckId, json);
      expect(back.pattern, report.pattern);
      expect(back.repetitionCount, report.repetitionCount);
      expect(back.issues.length, report.issues.length);
      expect(back.limitations.length, report.limitations.length);
      expect(back.confidence, closeTo(report.confidence, 0.11));
    });
  });
}
