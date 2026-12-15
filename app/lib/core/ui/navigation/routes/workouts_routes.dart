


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
    final detailController = assignmentId == null || source == null
        ? null
        : WorkoutDetailController(source, assignmentId);
    return WorkoutDetailScreen(
      assignmentId: assignmentId ?? '',
      controller: detailController,
      onViewPlan: () => Navigator.of(context).pushNamed(programme),
      // The play button on a row opens that movement's own page with what the
      // coach prescribed, so the sets he ticks there are the same rows.
      onOpenExercise: (exercise) async {
        await Navigator.of(context).pushNamed(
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
            assignmentId: assignmentId,
            workoutExerciseId: exercise.id,
            sets: exercise.sets,
            reps: exercise.reps,
            targetWeightKg: exercise.targetWeightKg,
            restSeconds: exercise.restSeconds,
          ),
        );
        // Coming back from a movement, the ticks and the finished session are
        // whatever the writes made them.
        await detailController?.load();
      },
    );
  },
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
        assignmentId: args.assignmentId,
        workoutExerciseId: args.workoutExerciseId,
        sets: args.sets,
        reps: args.reps,
        targetWeightKg: args.targetWeightKg,
        restSeconds: args.restSeconds,
        sessionSource: ServiceLocator.sessionSource,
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
