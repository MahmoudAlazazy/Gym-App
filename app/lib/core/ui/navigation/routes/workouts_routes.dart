// The workouts routes.

import '../../../../features/plan/presentation/program_week_host.dart';
import '../nav_support.dart';
import '../route_paths.dart';
import '../../../../features/catalogue/domain/entities/catalogue_exercise.dart';

/// His own workout, built by him: the card shape he approved, saved through the
/// API, with the catalogue picker behind the add button. One builder, two doors.
Widget _ownPlanBuilder(BuildContext context) => OwnPlanBuilderScreen(
      source: ServiceLocator.ownWorkoutSource,
      pickExercises: () async {
        final ids = await Navigator.of(context).push<Set<String>>(
          MaterialPageRoute(
            builder: (_) => ExercisePickerScreen(
              search: ServiceLocator.searchExercises,
              onDone: (selected) => Navigator.of(context).pop(selected),
            ),
          ),
        );
        if (ids == null || ids.isEmpty) return null;
        final repo = ServiceLocator.catalogueRepository;
        if (repo == null) return null;
        final rows = <CatalogueExercise>[];
        for (final id in ids) {
          final row = await repo.byId(id);
          if (row != null) rows.add(row);
        }
        return rows;
      },
      onSaved: (_) => Navigator.of(context).pop(true),
    );

Map<String, WidgetBuilder> get workoutsRoutes => {
      workoutDetail: (context) {
        // The argument is the assignment the client tapped, so the page shows
        // that session's exercises rather than whichever one is newest. Home passes
        // the id bare; the plan list passes it wrapped, and both have to open.
        final arguments = ModalRoute.of(context)?.settings.arguments;
        final assignmentId = arguments is WorkoutArgs
            ? arguments.assignmentId
            : arguments as String?;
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
            final arabic = Localizations.localeOf(context).languageCode == 'ar';
            await Navigator.of(context).pushNamed(
              exerciseDetail,
              arguments: ExerciseArgs(
                // What he reads follows his language; the muscle map is fed the
                // catalogue's own English muscle words, which is what it knows.
                name: arabic && (exercise.nameAr?.trim().isNotEmpty ?? false)
                    ? exercise.nameAr!.trim()
                    : exercise.name,
                targetMuscle: exercise.targetMuscle,
                secondaryMuscles: exercise.secondaryMuscles,
                bodyPart:
                    arabic && (exercise.bodyPartAr?.trim().isNotEmpty ?? false)
                        ? exercise.bodyPartAr!.trim()
                        : exercise.bodyPart,
                equipment:
                    arabic && (exercise.equipmentAr?.trim().isNotEmpty ?? false)
                        ? exercise.equipmentAr!.trim()
                        : exercise.equipment,
                instructions: arabic && exercise.instructionsAr.isNotEmpty
                    ? exercise.instructionsAr
                    : exercise.instructions,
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
            // The week the coach sent, read from the API, not the demo week.
            child: ProgramWeekHost(source: ServiceLocator.programmeSource),
          ),
      // The client app has no coach logging in to build a workout, so this route
      // opens the client's own builder, the same one the plan tab offers.
      workoutBuilder: _ownPlanBuilder,
      ownPlanBuilder: _ownPlanBuilder,
      pushDay: (context) {
        // The session the server holds for today, with the coach it belongs to and
        // the exercises in it. Start opens that same assignment.
        final controller = HomeController(ServiceLocator.loadHomeOverview)
          ..load();
        final overview = controller.overview;
        return PushDayScreen(
          controller: controller,
          // The play button opens the exercise itself, with the session it belongs
          // to, so the page can write the ticks for this assignment.
          onOpenExercise: (exercise) => Navigator.of(context).pushNamed(
            exerciseDetail,
            arguments: ExerciseArgs(
              name: exercise.name,
              mediaUrl: exercise.mediaUrl,
              mediaClipUrl: exercise.clipUrl,
              targetMuscle: exercise.targetMuscle,
              assignmentId: overview?.today?.assignmentId,
              workoutExerciseId: exercise.id,
              sets: exercise.sets,
              reps: exercise.reps,
            ),
          ),
        );
      },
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
        final args = RouteArgs.require<ExerciseArgs>(
            ModalRoute.of(context)?.settings.arguments);
        if (args == null) return const RouteErrorScreen(route: exerciseDetail);
        return EntryBarHost(
          entries: [
            NavEntry(
                AppLocalizations.of(context).navMuscleMap,
                () => Navigator.of(context)
                    .pushNamed(muscleMap, arguments: args)),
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
        final args = RouteArgs.require<ExerciseArgs>(
            ModalRoute.of(context)?.settings.arguments);
        if (args == null) return const RouteErrorScreen(route: muscleMap);
        return MuscleMapScreen(
          exerciseName: args.name,
          targetMuscle: args.targetMuscle ?? 'Chest',
          secondaryMuscles: args.secondaryMuscles,
        );
      },
    };
