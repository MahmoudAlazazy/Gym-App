


// The plan routes.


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
        onBuildOwn: () => Navigator.of(context).pushNamed(workoutBuilder),
      ),
  programme: (context) => ProgrammeScreen(
        controller: ProgrammeController(ServiceLocator.programmeSource),
      ),
  clientPlan: (context) {
    final args =
        RouteArgs.require<ClientPlanArgs>(ModalRoute.of(context)?.settings.arguments);
    return EntryBarHost(
      entries: [
        NavEntry(AppLocalizations.of(context).navProgramWeek, () => Navigator.of(context).pushNamed(programWeek)),
      ],
      child: ClientPlanScreen(
        sessions: args?.sessions ?? const [],
        coachName: args?.coachName ?? 'Ahmed Khaled',
        onOpenSession: (session) => Navigator.of(context)
            .pushNamed(workoutDetail, arguments: WorkoutArgs(session.assignmentId)),
      ),
    );
  },
};
