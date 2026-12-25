import '../../../core/network/api_client.dart';
import '../domain/analysis_report.dart';
import 'analysis_report_json.dart';
import 'coach_review_json.dart';
import '../domain/analysis_repository.dart';
import '../domain/coach_review.dart';

/// Analyses through the FIT CLUB API, on the coach's own clip.
///
/// The coach is authorized by the same rule as the clip itself: the server
/// answers only for a clip that belongs to him, so a coach cannot read or write
/// an analysis of another coach's client by guessing an id.
class ApiAnalysisRepository implements AnalysisRepository {
  ApiAnalysisRepository(this._api);

  final ApiClient _api;

  @override
  Future<AnalysisRecord> load(String formCheckId) async {
    final data = await _api.get('/api/v1/coach/form-checks/$formCheckId/analysis');
    if (data is! Map<String, dynamic>) return AnalysisRecord.empty;
    final rawReport = data['report'];
    final rawReview = data['review'];
    return AnalysisRecord(
      report: rawReport is Map<String, dynamic>
          ? analysisReportFromJson(formCheckId, rawReport)
          : null,
      review: rawReview is Map<String, dynamic>
          ? coachReviewFromJson(formCheckId, rawReview)
          : null,
    );
  }

  @override
  Future<void> saveReport(AnalysisReport report) async {
    await _api.put(
      '/api/v1/coach/form-checks/${report.formCheckId}/analysis',
      body: report.toJson(),
    );
  }

  @override
  Future<void> saveReview(CoachReview review) async {
    await _api.put(
      '/api/v1/coach/form-checks/${review.formCheckId}/analysis/review',
      body: review.toJson(),
    );
  }
}
