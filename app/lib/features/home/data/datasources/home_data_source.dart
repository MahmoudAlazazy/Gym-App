import '../../domain/entities/home_overview.dart';

/// What the home screen needs, from whichever backend answers.
abstract class HomeDataSource {
  Future<HomeOverview> load({required DateTime today});
}
