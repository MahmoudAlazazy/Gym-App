import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/app_routes.dart';


void main() {
  test('every screen that had no route now has one', () {
    final routes = AppRoutes.map.keys.toSet();
    for (final route in [
      AppRoutes.targets,
      AppRoutes.programWeek,
      AppRoutes.workoutBuilder,
      AppRoutes.sessionLog,
      AppRoutes.mealLog,
      AppRoutes.mealCheckIn,
    ]) {
      expect(routes, contains(route), reason: '$route is missing from the table');
    }
  });

  // OPEN: the meal-log add tap is wired in the router but did not fire in the
  // harness when this was written. It is unproven, not passing, and is listed
  // as such in the QA report.
}
