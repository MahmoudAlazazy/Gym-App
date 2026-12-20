import '../../../../core/error/app_exception.dart';
import '../../domain/entities/progress_summary.dart';
import '../../domain/repositories/progress_repository.dart';
import '../datasources/progress_data_source.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  const ProgressRepositoryImpl(this._remote);

  final ProgressDataSource _remote;

  @override
  Future<ProgressSummary> load() async {
    try {
      return await _remote.load();
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
