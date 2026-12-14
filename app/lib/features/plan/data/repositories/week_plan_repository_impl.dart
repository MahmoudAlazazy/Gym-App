import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/week_plan.dart';
import '../../domain/repositories/week_plan_repository.dart';
import '../datasources/week_plan_remote_data_source.dart';

class WeekPlanRepositoryImpl implements WeekPlanRepository {
  const WeekPlanRepositoryImpl(this._remote);

  final WeekPlanRemoteDataSource _remote;

  @override
  Future<WeekPlan?> current({required DateTime today}) async {
    try {
      return await _remote.current(today: today);
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
