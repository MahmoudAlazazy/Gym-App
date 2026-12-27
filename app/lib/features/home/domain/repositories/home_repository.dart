import '../entities/home_overview.dart';

/// The client's home screen, in one read.
abstract interface class HomeRepository {
  Future<HomeOverview> load({required DateTime today});
}
