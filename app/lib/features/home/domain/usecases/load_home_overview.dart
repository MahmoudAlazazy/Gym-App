import '../entities/home_overview.dart';
import '../repositories/home_repository.dart';

class LoadHomeOverview {
  const LoadHomeOverview(this._repository);

  final HomeRepository _repository;

  Future<HomeOverview> call({required DateTime today}) =>
      _repository.load(today: today);
}
