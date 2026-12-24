import '../../../../core/error/repository_guard.dart';
import '../../domain/entities/week_plan.dart';
import '../../domain/repositories/week_plan_repository.dart';
import '../datasources/week_plan_data_source.dart';

class WeekPlanRepositoryImpl implements WeekPlanRepository {
  const WeekPlanRepositoryImpl(this._remote);

  final WeekPlanDataSource _remote;

  @override
  Future<WeekPlan?> current({required DateTime today}) async {
    return guardRepository(() async {
      return await _remote.current(today: today);
    });
  }
}
