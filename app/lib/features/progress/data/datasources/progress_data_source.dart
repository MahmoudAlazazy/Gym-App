import '../../domain/entities/progress_summary.dart';

/// What a progress source has to answer: the client's own summary.
abstract interface class ProgressDataSource {
  Future<ProgressSummary> load();
}
