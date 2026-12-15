


// The workouts routes.


import '../nav_support.dart';
import '../route_paths.dart';
import '../../../../features/catalogue/domain/entities/catalogue_exercise.dart';

Map<String, WidgetBuilder> get workoutsRoutes => {
  workoutDetail: (context) {
    // The argument is the assignment the client tapped, so the page shows
    // that session's exercises rather than whichever one is newest.
    final assignmentId = ModalRoute.of(context)?.settings.arguments as String?;
    final source = ServiceLocator.workoutDetailSource;
    return WorkoutDetailScreen(
      assignmentId: assignmentId ?? '',
      controller: assignmentId == null || source == null
          ? null
          : WorkoutDetailController(source, assignmentId),
      onViewPlan: () => Navigator.of(context).pushNamed(programme),
      onStart: () async {
        final finished = await Navigator.of(context)
            .pushNamed(session, arguments: assignmentId);
        // A finished session has nothing left to look at on the plan, so
        // the client lands back on home with his progress refreshed.
        if (finished == true && context.mounted) Navigator.of(context).pop(true);
      },
    );
  },
  session: (context) {
    final assignmentId = ModalRoute.of(context)?.settings.arguments as String?;
    return ActiveSessionScreen(
      assignmentId: assignmentId ?? '',
      detailSource: ServiceLocator.workoutDetailSource,
      sessionSource: ServiceLocator.sessionSource,
    );
  },
  sessionLog: (_) => const SessionLogScreen(),
  // With onAddEntry the log is live: the add button opens the check-in
  // for the slot it was tapped on.
  programWeek: (context) => EntryBarHost(
        entries: [
          NavEntry(AppLocalizations.of(context).navWorkoutDetail,
              () => Navigator.of(context).pushNamed(workoutDetail)),
        ],
        child: const ProgramWeekScreen(),
      ),
  workoutBuilder: (_) => const WorkoutBuilderScreen(),
  pushDay: (context) => EntryBarHost(
        entries: [
          NavEntry(AppLocalizations.of(context).navWorkoutPlan, () => Navigator.of(context).pushNamed(workoutPlan)),
        ],
        child: const PushDayScreen(),
      ),
  workoutPlan: (_) => const WorkoutPlanScreen(),
  exerciseBrowse: (context) => ExerciseBrowseScreen(
        browse: ServiceLocator.browseCatalogue,
        onOpen: (Object? exercise) {
          if (exercise is! CatalogueExercise) return;
          Navigator.of(context).pushNamed(
            exerciseDetail,
            arguments: ExerciseArgs(
              name: exercise.name,
              targetMuscle: exercise.targetMuscle,
              secondaryMuscles: exercise.secondaryMuscles,
              bodyPart: exercise.bodyPart,
              equipment: exercise.equipment,
              instructions: exercise.instructions,
              mediaUrl: exercise.mediaUrl,
              mediaClipUrl: exercise.mediaClipUrl,
            ),
          );
        },
      ),
  exerciseDetail: (context) {
    final args =
        RouteArgs.require<ExerciseArgs>(ModalRoute.of(context)?.settings.arguments);
    if (args == null) return const RouteErrorScreen(route: exerciseDetail);
    return EntryBarHost(
      entries: [
        NavEntry(AppLocalizations.of(context).navMuscleMap,
            () => Navigator.of(context).pushNamed(muscleMap, arguments: args)),
      ],
      child: ExerciseDetailScreen(
        name: args.name,
        mediaUrl: args.mediaUrl,
        mediaClipUrl: args.mediaClipUrl,
        bodyPart: args.bodyPart,
        equipment: args.equipment,
        instructions: args.instructions,
        setsReps: args.setsReps,
        targetMuscle: args.targetMuscle,
        secondaryMuscles: args.secondaryMuscles,
      ),
    );
  },
  exercisePicker: (_) => CataloguePickerHost(
        browse: ServiceLocator.browseCatalogue,
      ),
  muscleMap: (context) {
    final args =
        RouteArgs.require<ExerciseArgs>(ModalRoute.of(context)?.settings.arguments);
    if (args == null) return const RouteErrorScreen(route: muscleMap);
    return MuscleMapScreen(
      exerciseName: args.name,
      targetMuscle: args.targetMuscle ?? 'Chest',
      secondaryMuscles: args.secondaryMuscles,
    );
  },
};
