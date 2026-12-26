// The tools routes.

import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get toolsRoutes => {
      targets: (context) => TargetsHost(
            loadUser: ServiceLocator.loadCurrentUser,
            loadGoal: ServiceLocator.loadGoalProfile,
            loadCurrent: ServiceLocator.loadCurrentTarget,
            suggest: ServiceLocator.suggestTargets,
            // The one write on that page. Without it the approve button has
            // nothing to call, and the screen keeps it disabled: a client with
            // no coach could never put a target on his own account.
            accept: ServiceLocator.acceptTargets,
          ),
    };
