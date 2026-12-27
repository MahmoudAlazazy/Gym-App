import '../entities/progress_summary.dart';
import '../repositories/progress_repository.dart';

class LoadProgress {
  const LoadProgress(this._repository);

  final ProgressRepository _repository;

  Future<ProgressSummary> call() => _repository.load();
}
