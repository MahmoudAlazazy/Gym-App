import 'analysis_report.dart';
import 'coach_review.dart';

/// A clip's analysis and the coach's review of it, as they were last stored.
class AnalysisRecord {
  const AnalysisRecord({this.report, this.review});

  final AnalysisReport? report;
  final CoachReview? review;

  bool get isEmpty => report == null && review == null;

  static const AnalysisRecord empty = AnalysisRecord();
}

/// Where an analysis and its review are kept.
///
/// The report is the machine's record and the review is the coach's; they are
/// stored separately so a client can never be sent the first one by accident.
abstract class AnalysisRepository {
  Future<AnalysisRecord> load(String formCheckId);

  Future<void> saveReport(AnalysisReport report);

  Future<void> saveReview(CoachReview review);
}
