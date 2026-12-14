import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/exercise_attribution.dart';
import '../../domain/repositories/attribution_repository.dart';
import '../datasources/attribution_remote_data_source.dart';

class AttributionRepositoryImpl implements AttributionRepository {
  const AttributionRepositoryImpl(this._remote);

  final AttributionRemoteDataSource _remote;

  @override
  Future<List<ExerciseAttribution>> attributions() async {
    try {
      return await _remote.attributions();
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
