


// The plan routes.


import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get planRoutes => {
  yourPlan: (_) => YourPlanScreen(
        controller: WeekPlanController(ServiceLocator.loadWeekPlan),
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
