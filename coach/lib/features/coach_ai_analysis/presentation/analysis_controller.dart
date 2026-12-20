import '../../../core/state/controller.dart';
import '../data/analysis_pipeline.dart';
import '../domain/analysis_report.dart';
import '../domain/analysis_repository.dart';
import '../domain/coach_review.dart';
import '../domain/exercise_spec.dart';
import '../domain/pose.dart';


/// One clip's analysis, as the workspace holds it.
///
/// It owns three things that are deliberately separate: the report the rules
/// produced, the coach's review of it, and the poses the skeleton is drawn from.
/// The review is the only one that can reach the client.
class AnalysisController extends Controller {
  AnalysisController({
    required this.formCheckId,
    required this.videoUrl,
    required this.pipeline,
    required this.repository,
    ExerciseSpec? exercise,
    this.arabic = true,
  })  : _spec = exercise,
        review = CoachReview(formCheckId: formCheckId);

  final String formCheckId;
  final String videoUrl;
  final AnalysisPipeline pipeline;
  final AnalysisRepository repository;

  /// The language the report's own label is written in when the run happens.
  final bool arabic;

  ExerciseSpec? _spec;
  AnalysisReport? _report;
  CoachReview review;
  AnalysisProgress progress = AnalysisProgress.idle;
  List<PoseFrame> poses = const <PoseFrame>[];
  bool _cancelRequested = false;
  bool sent = false;

  /// True when the report exists on this phone only, because the server did not
  /// take it. The coach is told; the answer still goes out through the clip's
  /// own reply, which is the path that already works.
  bool notStored = false;

  /// True once the stored analysis has been read, so the screen does not show
  /// "nothing yet" while it is still loading.
  bool loaded = false;

  ExerciseSpec? get exercise => _spec;

  AnalysisReport? get report => _report;

  bool get running => progress.stage == AnalysisStage.downloading ||
      progress.stage == AnalysisStage.opening ||
      progress.stage == AnalysisStage.inferring ||
      progress.stage == AnalysisStage.reporting;

  bool get canAnalyse => _spec != null && !running && videoUrl.trim().isNotEmpty;

  /// The report is the machine's; the review is what he will send.
  bool get hasAccepted => _report != null &&
      _report!.issues.any((issue) => review.decisionFor(issue.code) == FindingDecision.accepted);

  /// Reads a stored analysis and the review that goes with it. A server that
  /// does not have the endpoint yet is not an error the coach should see: it
  /// just means there is nothing stored.
  Future<void> load() async {
    await run(() async {
      final record = await repository.load(formCheckId);
      _report = record.report;
      if (record.review != null) review = record.review!;
      loaded = true;
    });
    if (hasFailed) {
      clearFailure();
      loaded = true;
    }
  }

  void chooseExercise(ExerciseSpec spec) {
    if (_spec?.id == spec.id) return;
    _spec = spec;
    notifyListeners();
  }

  void cancel() {
    if (!running) return;
    _cancelRequested = true;
    notifyListeners();
  }

  /// Runs the whole pipeline on this phone.
  Future<void> analyse({DateTime Function() now = DateTime.now}) async {
    final spec = _spec;
    if (spec == null) return;
    _cancelRequested = false;
    sent = false;
    notStored = false;
    poses = const <PoseFrame>[];
    _report = null;
    review = CoachReview(formCheckId: formCheckId);

    final result = await run(() async {
      final run = await pipeline.analyse(
        formCheckId: formCheckId,
        videoUrl: videoUrl,
        spec: spec,
        exerciseLabel: spec.label(arabic),
        onProgress: (value) {
          progress = value;
          notifyListeners();
        },
        isCancelled: () => _cancelRequested,
        now: now,
      );
      _report = run.report;
      poses = run.poses;
    });

    if (!result) {
      // The pipeline reports its own failures as a report with a reason; only a
      // throw gets here (a cancelled run, or a bug).
      if (progress.stage == AnalysisStage.cancelled) clearFailure();
      return;
    }

    final report = _report;
    if (report == null || !report.isUsable) return;
    try {
      await repository.saveReport(report);
    } catch (_) {
      notStored = true;
    }
    notifyListeners();
  }

  void decide(String code, FindingDecision decision) {
    review = review.decide(code, decision);
    sent = false;
    notifyListeners();
  }

  void editFinding(String code, String? text) {
    review = review.edit(code, text);
    sent = false;
    notifyListeners();
  }

  void addMark(int timestampMs, String note) {
    if (note.trim().isEmpty) return;
    review = review.addMark(TimestampMark(timestampMs: timestampMs, note: note.trim()));
    sent = false;
    notifyListeners();
  }

  void removeMark(int timestampMs) {
    review = review.removeMarkAt(timestampMs);
    sent = false;
    notifyListeners();
  }

  void setNotes(String value) {
    review = review.withNotes(value);
    sent = false;
    notifyListeners();
  }

  /// The message that will reach the client, built only from what he kept.
  String? buildMessage(AnalysisTextBuilder text) {
    final report = _report;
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
    DateTime Function() now = DateTime.now,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return false;
    final ok = await deliver(trimmed);
    if (!ok) return false;
    review = review.approved(now());
    sent = true;
    notifyListeners();
    try {
      await repository.saveReview(review);
    } catch (_) {
      notStored = true;
      notifyListeners();
    }
    return true;
  }

  /// The pose to draw at a moment: the nearest sampled frame.
  PoseFrame? poseAt(int timestampMs, {int toleranceMs = 400}) {
    PoseFrame? best;
    var bestGap = 1 << 30;
    for (final frame in poses) {
      if (!frame.hasPose) continue;
      final gap = (frame.timestampMs - timestampMs).abs();
      if (gap < bestGap && gap <= toleranceMs) {
        best = frame;
        bestGap = gap;
      }
    }
    return best;
  }

  bool get hasPoses => poses.any((frame) => frame.hasPose);
}

/// The two functions the controller needs from the text layer, kept as an
/// interface so the controller does not depend on a language.
abstract class AnalysisTextBuilder {
  String findingLine(FormIssue issue);

  String stamp(int timestampMs);
}
