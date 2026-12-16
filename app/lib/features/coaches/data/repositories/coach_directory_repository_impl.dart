import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/coach.dart';
import '../../domain/repositories/coach_directory_repository.dart';
import '../datasources/coach_remote_data_source.dart';

/// Same error convention as the rest of the app: one [AppException] out of the
/// data layer, carrying the provider's own code and message.
class CoachDirectoryRepositoryImpl implements CoachDirectoryRepository {
  const CoachDirectoryRepositoryImpl(this._remote);

  final CoachRemoteDataSource _remote;

  @override
  Future<List<Coach>> listed(
          {String? query, String? specialty, int limit = 50}) =>
      _guard(() =>
          _remote.listed(query: query, specialty: specialty, limit: limit));

  @override
  Future<Coach?> byId(String id) => _guard(() => _remote.byId(id));

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
