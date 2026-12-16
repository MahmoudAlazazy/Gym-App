// The plan routes.

import '../../../di/service_locator.dart';
import '../../../../features/plan/presentation/client_plan_host.dart';
import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get planRoutes => {
      yourPlan: (context) => YourPlanScreen(
            controller: WeekPlanController(ServiceLocator.loadWeekPlan),
            onOpenSession: (session) {
              final id = session.assignmentId;
              if (id == null || id.isEmpty) return;
              Navigator.of(context)
                  .pushNamed(workoutDetail, arguments: WorkoutArgs(id));
            },
            // No plan from a coach, and nothing of his own: the way into the builder.
            onBuildOwn: () => Navigator.of(context).pushNamed(ownPlanBuilder),
          ),
      clientPlan: (context) => ClientPlanHost(
            loadWeek: ServiceLocator.loadWeekPlan,
            onOpenSession: (session) {
              if (session.assignmentId.isEmpty) return;
              Navigator.of(context).pushNamed(workoutDetail,
                  arguments: WorkoutArgs(session.assignmentId));
            },
          ),
    };
