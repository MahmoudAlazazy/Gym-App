import 'dart:math' as math;

import '../analysis_report.dart';
import 'pose_series.dart';

/// What the clip's movement came to: the phases, the reps, and how they were
/// paced.
class MovementAnalysis {
  const MovementAnalysis({
    required this.phases,
    required this.repetitions,
    required this.tempo,
    required this.range,
    required this.minAngle,
    required this.maxAngle,
    required this.signalLabel,
  });

  final List<MovementPhase> phases;
  final List<DetectedRepetition> repetitions;
  final TempoSummary tempo;

  /// How far the signal travelled across the clip, in degrees.
  final double range;
  final double minAngle;
  final double maxAngle;
  final String signalLabel;

  static const MovementAnalysis empty = MovementAnalysis(
    phases: <MovementPhase>[],
    repetitions: <DetectedRepetition>[],
    tempo: TempoSummary.empty,
    range: 0,
    minAngle: 0,
    maxAngle: 0,
    signalLabel: '',
  );

  bool get hasMovement => repetitions.isNotEmpty;

  /// The value of the signal at a moment, taken from the rep that covers it.
  double? angleAt(int timestampMs) {
    for (final rep in repetitions) {
      if (timestampMs >= rep.startMs && timestampMs <= rep.endMs) {
        // The turn is where the body is at the far end of the range, which is
        // the moment a form check is about.
        return timestampMs >= rep.turnMs ? rep.minAngle : rep.maxAngle;
      }
    }
    return null;
  }
}

/// Finds the repetitions in a joint's angle series.
///
/// The rule is a hysteresis band, not a threshold: the body has to travel most
/// of the way to the far end and then most of the way back before a rep counts.
/// A single threshold would count every jitter around it, and a rep counter that
/// counts jitter is worse than no counter, because the coach would believe it.
class MovementPhaseDetector {
  const MovementPhaseDetector({
    this.nearBand = 0.2,
    this.farBand = 0.8,
    this.minRepDurationMs = 350,
  });

  /// How close to the start of the range counts as being there, as a fraction
  /// of the range.
  final double nearBand;

  /// How far along the range counts as reaching the effort end.
  final double farBand;

  /// Anything shorter than this is not a repetition, it is a twitch.
  final int minRepDurationMs;

  MovementAnalysis analyse({
    required JointAngleSeries signal,
    required bool decreasesOnEffort,
    required double minRange,
  }) {
    final samples = signal.usable;
    if (samples.length < 3) {
      return MovementAnalysis.empty.copyWith(signalLabel: signal.label);
    }

    var min = double.infinity;
    var max = -double.infinity;
    for (final sample in samples) {
      min = math.min(min, sample.degrees);
      max = math.max(max, sample.degrees);
    }
    final range = max - min;
    if (range < minRange) {
      return MovementAnalysis(
        phases: const <MovementPhase>[],
        repetitions: const <DetectedRepetition>[],
        tempo: TempoSummary.empty,
        range: range,
        minAngle: min,
        maxAngle: max,
        signalLabel: signal.label,
      );
    }

    // Work in "how far along the range" space, with 1 at the end the effort
    // travels towards. Then the same state machine serves a squat (angle falls
    // on the way down) and a lateral raise (angle rises on the way up).
    double progress(AngleSample sample) {
      final raw = (sample.degrees - min) / range;
      return decreasesOnEffort ? 1 - raw : raw;
    }

    final reps = <DetectedRepetition>[];
    final phases = <MovementPhase>[];
    var atNear = false; // at the end the rep starts and finishes
    var nearStartMs = samples.first.timestampMs;
    var nearValue = samples.first.degrees;
    int? turnMs;
    var turnValue = samples.first.degrees;

    for (final sample in samples) {
      final p = progress(sample);
      if (!atNear && p <= nearBand) {
        // Coming back to the start of the range: close a rep if one was open.
        atNear = true;
        if (turnMs != null && sample.timestampMs - nearStartMs >= minRepDurationMs) {
          reps.add(DetectedRepetition(
            index: reps.length + 1,
            startMs: nearStartMs,
            turnMs: turnMs,
            endMs: sample.timestampMs,
            minAngle: decreasesOnEffort ? turnValue : nearValue,
            maxAngle: decreasesOnEffort ? nearValue : turnValue,
          ));
        }
        turnMs = null;
        nearStartMs = sample.timestampMs;
        nearValue = sample.degrees;
      } else if (atNear && p >= farBand) {
        atNear = false;
        turnMs = sample.timestampMs;
        turnValue = sample.degrees;
      } else if (turnMs != null) {
        // Still at the far end: keep the extreme, which is where the body
        // actually got to.
        if (decreasesOnEffort ? sample.degrees < turnValue : sample.degrees > turnValue) {
          turnValue = sample.degrees;
          turnMs = sample.timestampMs;
        }
      } else if (atNear) {
        // Still near the start: the range may extend as the body settles.
        if (decreasesOnEffort ? sample.degrees > nearValue : sample.degrees < nearValue) {
          nearValue = sample.degrees;
        }
      }
    }

    // The phases, in order, contiguous: setup, then for each rep the half that
    // travels out, the turn, the half that comes back, and the pause at the top.
    var cursor = samples.first.timestampMs;
    for (final rep in reps) {
      if (rep.startMs > cursor) {
        phases.add(MovementPhase(
          kind: phases.isEmpty ? PhaseKind.setup : PhaseKind.top,
          startMs: cursor,
          endMs: rep.startMs,
          repetition: phases.isEmpty ? 0 : rep.index - 1,
        ));
      }
      phases.add(MovementPhase(
        kind: PhaseKind.eccentric,
        startMs: rep.startMs,
        endMs: rep.turnMs,
        repetition: rep.index,
      ));
      phases.add(MovementPhase(
        kind: PhaseKind.bottom,
        startMs: rep.turnMs,
        endMs: rep.turnMs,
        repetition: rep.index,
      ));
      phases.add(MovementPhase(
        kind: PhaseKind.concentric,
        startMs: rep.turnMs,
        endMs: rep.endMs,
        repetition: rep.index,
      ));
      cursor = rep.endMs;
    }

    return MovementAnalysis(
      phases: phases,
      repetitions: reps,
      tempo: _tempo(reps),
      range: range,
      minAngle: min,
      maxAngle: max,
      signalLabel: signal.label,
    );
  }

  TempoSummary _tempo(List<DetectedRepetition> reps) {
    if (reps.isEmpty) return TempoSummary.empty;
    var repTotal = 0;
    var eccentricTotal = 0;
    var concentricTotal = 0;
    for (final rep in reps) {
      repTotal += rep.durationMs;
      eccentricTotal += rep.eccentricMs;
      concentricTotal += rep.concentricMs;
    }
    final mean = repTotal / reps.length;

    double? consistency;
    if (reps.length >= 2) {
      var variance = 0.0;
      for (final rep in reps) {
        final delta = rep.durationMs - mean;
        variance += delta * delta;
      }
      final deviation = math.sqrt(variance / reps.length);
      consistency = mean == 0 ? null : (1 - deviation / mean).clamp(0.0, 1.0);
    }

    return TempoSummary(
      meanRepMs: mean.round(),
      meanEccentricMs: (eccentricTotal / reps.length).round(),
      meanConcentricMs: (concentricTotal / reps.length).round(),
      consistency: consistency,
    );
  }
}

extension on MovementAnalysis {
  MovementAnalysis copyWith({String? signalLabel}) => MovementAnalysis(
        phases: phases,
        repetitions: repetitions,
        tempo: tempo,
        range: range,
        minAngle: minAngle,
        maxAngle: maxAngle,
        signalLabel: signalLabel ?? this.signalLabel,
      );
}
