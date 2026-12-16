// The tools routes.

import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get toolsRoutes => {
      targets: (context) => TargetsHost(
            loadUser: ServiceLocator.loadCurrentUser,
            loadGoal: ServiceLocator.loadGoalProfile,
            loadCurrent: ServiceLocator.loadCurrentTarget,
            suggest: ServiceLocator.suggestTargets,
          ),
    };
