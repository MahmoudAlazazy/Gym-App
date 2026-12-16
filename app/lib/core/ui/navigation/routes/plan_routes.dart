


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
          Navigator.of(context).pushNamed(workoutDetail, arguments: WorkoutArgs(id));
        },
        // No plan from a coach, and nothing of his own: the way into the builder.
        onBuildOwn: () => Navigator.of(context).pushNamed(ownPlanBuilder),
      ),
  programme: (context) => ProgrammeScreen(
        controller: ProgrammeController(ServiceLocator.programmeSource),
      ),
  clientPlan: (context) => EntryBarHost(
        entries: [
          NavEntry(AppLocalizations.of(context).navProgramWeek,
              () => Navigator.of(context).pushNamed(programWeek)),
        ],
        // The week the coach sent, read from the API: the screen no longer
        // carries its own copy of the plan or a name it made up.
        child: ClientPlanHost(
          loadWeek: ServiceLocator.loadWeekPlan,
          onOpenSession: (session) {
            if (session.assignmentId.isEmpty) return;
            Navigator.of(context)
                .pushNamed(workoutDetail, arguments: WorkoutArgs(session.assignmentId));
          },
        ),
      ),
};
