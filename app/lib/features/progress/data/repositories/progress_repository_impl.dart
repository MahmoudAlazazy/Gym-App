import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/progress_summary.dart';
import '../../domain/repositories/progress_repository.dart';
import '../datasources/progress_remote_data_source.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  const ProgressRepositoryImpl(this._remote);

  final ProgressRemoteDataSource _remote;

  @override
  Future<ProgressSummary> load() async {
    try {
      return await _remote.load();
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
