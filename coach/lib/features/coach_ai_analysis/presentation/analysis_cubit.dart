import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/app_clock.dart';
import '../data/analysis_pipeline.dart';
import '../domain/analysis_report.dart';
import '../domain/analysis_repository.dart';
import '../domain/coach_review.dart';
import '../domain/exercise_spec.dart';
import '../domain/pose.dart';
import '../../../core/observability/app_log.dart';

/// One clip's analysis, as the workspace holds it.
///
/// Three things live here and stay separate: the report the rules produced, the
/// coach's review of it, and the poses the skeleton is drawn from. The review is
/// the only one that can reach the client.
class AnalysisState extends Equatable {
  const AnalysisState({
    required this.formCheckId,
    this.progress = AnalysisProgress.idle,
    this.report,
    this.poses = const <PoseFrame>[],
    this.review,
    this.exercise,
    this.busy = false,
    this.failure,
    this.sent = false,
    this.notStored = false,
    this.loaded = false,
    this.cancelRequested = false,
  });

  final String formCheckId;
  final AnalysisProgress progress;
  final AnalysisReport? report;
  final List<PoseFrame> poses;
  final CoachReview? review;
  final ExerciseSpec? exercise;
  final bool busy;
  final Object? failure;
  final bool sent;

  /// True when the report exists on this phone only, because the server did not
  /// take it.
  final bool notStored;

  /// True once the stored analysis has been read, so the screen does not show
  /// "nothing yet" while it is still loading.
  final bool loaded;

  final bool cancelRequested;

  bool get running =>
      progress.stage == AnalysisStage.downloading ||
      progress.stage == AnalysisStage.opening ||
      progress.stage == AnalysisStage.inferring ||
      progress.stage == AnalysisStage.reporting;

  bool get failed => failure != null;

  AnalysisState copyWith({
    AnalysisProgress? progress,
    AnalysisReport? report,
    bool clearReport = false,
    List<PoseFrame>? poses,
    CoachReview? review,
    ExerciseSpec? exercise,
    bool? busy,
    Object? failure,
    bool clearFailure = false,
    bool? sent,
    bool? notStored,
    bool? loaded,
    bool? cancelRequested,
  }) =>
      AnalysisState(
        formCheckId: formCheckId,
        progress: progress ?? this.progress,
        report: clearReport ? null : (report ?? this.report),
        poses: poses ?? this.poses,
        review: review ?? this.review,
        exercise: exercise ?? this.exercise,
        busy: busy ?? this.busy,
        failure: clearFailure ? null : (failure ?? this.failure),
        sent: sent ?? this.sent,
        notStored: notStored ?? this.notStored,
        loaded: loaded ?? this.loaded,
        cancelRequested: cancelRequested ?? this.cancelRequested,
      );

  @override
  List<Object?> get props =>
      [formCheckId, progress, report, poses, review, exercise, busy, failure, sent, notStored, loaded, cancelRequested];
}

class AnalysisCubit extends Cubit<AnalysisState> {
  AnalysisCubit({
    required this.formCheckId,
    required this.videoUrl,
    required this.pipeline,
    required this.repository,
    ExerciseSpec? exercise,
    this.arabic = true,
  }) : super(AnalysisState(
          formCheckId: formCheckId,
          exercise: exercise,
          review: CoachReview(formCheckId: formCheckId),
        ));

  final String formCheckId;
  final String videoUrl;
  final AnalysisPipeline pipeline;
  final AnalysisRepository repository;

  /// The language the report's own label is written in when the run happens.
  final bool arabic;

  CoachReview get review => state.review ?? CoachReview(formCheckId: formCheckId);
  AnalysisReport? get report => state.report;
  List<PoseFrame> get poses => state.poses;
  AnalysisProgress get progress => state.progress;
  ExerciseSpec? get exercise => state.exercise;
  bool get running => state.running;
  bool get sent => state.sent;
  bool get notStored => state.notStored;
  bool get loaded => state.loaded;
  bool get busy => state.busy;
  bool get hasFailed => state.failed;

  bool get canAnalyse => state.exercise != null && !running && videoUrl.trim().isNotEmpty;

  bool get hasPoses => state.poses.any((frame) => frame.hasPose);

  /// The report is the machine's; the review is what he will send.
  bool get hasAccepted =>
      report != null &&
      report!.issues.any((issue) => review.decisionFor(issue.code) == FindingDecision.accepted);

  /// Reads a stored analysis and the review that goes with it. A server that
  /// does not have the endpoint yet is not an error the coach should see: it
  /// just means there is nothing stored.
  Future<void> load() async {
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      final record = await repository.load(formCheckId);
      if (isClosed) return;
      emit(state.copyWith(
        busy: false,
        report: record.report,
        review: record.review,
        loaded: true,
      ));
    } catch (error, stack) {
      AppLog.warn('analysis_cubit', error, stack);
      if (isClosed) return;
      // Nothing stored is not a failure the coach can act on.
      emit(state.copyWith(busy: false, loaded: true));
    }
  }

  void chooseExercise(ExerciseSpec spec) {
    if (state.exercise?.id == spec.id) return;
    emit(state.copyWith(exercise: spec));
  }

  void cancel() {
    if (!running) return;
    emit(state.copyWith(cancelRequested: true));
  }

  /// Runs the whole pipeline on this phone.
  Future<void> analyse({DateTime Function() now = AppClock.now}) async {
    final spec = state.exercise;
    if (spec == null) return;
    emit(state.copyWith(
      cancelRequested: false,
      sent: false,
      notStored: false,
      poses: const <PoseFrame>[],
      clearReport: true,
      review: CoachReview(formCheckId: formCheckId),
      busy: true,
      clearFailure: true,
    ));

    AnalysisReport? produced;
    List<PoseFrame> poses = const <PoseFrame>[];
    try {
      final run = await pipeline.analyse(
        formCheckId: formCheckId,
        videoUrl: videoUrl,
        spec: spec,
        exerciseLabel: spec.label(arabic),
        onProgress: (value) {
          if (isClosed) return;
          emit(state.copyWith(progress: value));
        },
        isCancelled: () => state.cancelRequested,
        now: now,
      );
      produced = run.report;
      poses = run.poses;
    } catch (error) {
      if (isClosed) return;
      // The pipeline reports its own failures as a report with a reason; only a
      // throw gets here (a cancelled run, or a bug).
      final cancelled = state.progress.stage == AnalysisStage.cancelled;
      emit(state.copyWith(busy: false, failure: cancelled ? null : error, clearFailure: cancelled));
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(busy: false, report: produced, poses: poses));

    final report = produced;
    if (!report.isUsable) return;
    try {
      await repository.saveReport(report);
    } catch (error, stack) {
      AppLog.warn('analysis_cubit', error, stack);
      if (isClosed) return;
      emit(state.copyWith(notStored: true));
    }
  }

  void decide(String code, FindingDecision decision) {
    emit(state.copyWith(review: review.decide(code, decision), sent: false));
  }

  void editFinding(String code, String? text) {
    emit(state.copyWith(review: review.edit(code, text), sent: false));
  }

  void addMark(int timestampMs, String note) {
    if (note.trim().isEmpty) return;
    emit(state.copyWith(
      review: review.addMark(TimestampMark(timestampMs: timestampMs, note: note.trim())),
      sent: false,
    ));
  }

  void removeMark(int timestampMs) {
    emit(state.copyWith(review: review.removeMarkAt(timestampMs), sent: false));
  }

  void setNotes(String value) {
    emit(state.copyWith(review: review.withNotes(value), sent: false));
  }

  /// The message that will reach the client, built only from what he kept.
  String? buildMessage(AnalysisTextBuilder text) {
    final report = this.report;
    if (report == null) return null;
    return review.approvedFeedback(
      report.orderedIssues,
      line: text.findingLine,
      stamp: text.stamp,
    );
  }

  /// Sends the reviewed feedback through the clip's own reply, and records the
  /// review beside the report. The message is what matters: if the review cannot
  /// be stored, it is not treated as a failed send.
  Future<bool> send(
    String body, {
    required Future<bool> Function(String body) deliver,
    DateTime Function() now = AppClock.now,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return false;
    final ok = await deliver(trimmed);
    if (!ok || isClosed) return false;
    emit(state.copyWith(review: review.approved(now()), sent: true));
    try {
      await repository.saveReview(review);
    } catch (error, stack) {
      AppLog.warn('analysis_cubit', error, stack);
      if (isClosed) return true;
      emit(state.copyWith(notStored: true));
    }
    return true;
  }

  /// The pose to draw at a moment: the nearest sampled frame.
  PoseFrame? poseAt(int timestampMs, {int toleranceMs = 400}) {
    PoseFrame? best;
    var bestGap = 1 << 30;
    for (final frame in state.poses) {
      if (!frame.hasPose) continue;
      final gap = (frame.timestampMs - timestampMs).abs();
      if (gap < bestGap && gap <= toleranceMs) {
        best = frame;
        bestGap = gap;
      }
    }
    return best;
  }
}

/// The two functions the workspace needs from the text layer, kept as an
/// interface so it does not depend on a language.
abstract class AnalysisTextBuilder {
  String findingLine(FormIssue issue);

  String stamp(int timestampMs);
}
