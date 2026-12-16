import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/goal_profile.dart';
import '../../domain/repositories/goal_profile_repository.dart';
import '../datasources/goal_profile_remote_data_source.dart';

/// One [AppException] out of the data layer, carrying the provider's own code.
class GoalProfileRepositoryImpl implements GoalProfileRepository {
  const GoalProfileRepositoryImpl(this._remote);

  final GoalProfileRemoteDataSource _remote;

  @override
  Future<GoalProfile?> load() => _guard(_remote.load);

  @override
  Future<GoalProfile> save(GoalAnswers answers) =>
      _guard(() => _remote.save(answers));

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on AppException {
      rethrow;
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
