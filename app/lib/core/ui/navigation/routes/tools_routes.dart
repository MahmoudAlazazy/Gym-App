


// The tools routes.


import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get toolsRoutes => {
  targets: (context) {
    final name = ModalRoute.of(context)?.settings.arguments as String?;
    return TargetsScreen(
      clientName: name ?? 'Omar Hassan',
      suggestion: TargetCalculator.suggest(
        weightKg: 78.5,
        goal: FitnessGoal.buildMuscle,
        daysPerWeek: 4,
      ),
    );
  },
};
