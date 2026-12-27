import '../../../../core/error/repository_guard.dart';
import '../../domain/entities/home_overview.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_data_source.dart';

class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._remote);

  final HomeDataSource _remote;

  @override
  Future<HomeOverview> load({required DateTime today}) async {
    return guardRepository(() async {
      return await _remote.load(today: today);
    });
  }
}
