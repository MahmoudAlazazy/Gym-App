// The workouts routes.

import '../../../../features/workouts/presentation/workout_detail_cubit.dart';
import '../nav_support.dart';

import 'package:go_router/go_router.dart';
import '../route_paths.dart';
import '../../../../features/catalogue/domain/entities/catalogue_exercise.dart';
import '../../../../features/catalogue/presentation/screens/all_exercises_screen.dart';
import '../../../../features/workouts/data/datasources/api_own_workout_source.dart';
import '../../../../features/workouts/data/datasources/api_workout_detail_source.dart';

/// His own workout, built by him: the card shape he approved, saved through the
/// API, with the catalogue picker behind the add button. One builder, two doors.
Widget _ownPlanBuilder(BuildContext context) {
  // A movement the catalogue handed over arrives as the session's first row.
  final seed = ModalRoute.of(context)?.settings.arguments;
  final initial =
      seed is List<OwnWorkoutItem> ? seed : const <OwnWorkoutItem>[];
  return OwnPlanBuilderScreen(
    source: ServiceLocator.ownWorkoutSource,
    initialItems: initial,
    pickExercises: () async {
      final ids = await Navigator.of(context).push<Set<String>>(
        MaterialPageRoute(
          // The picker reads the same catalogue the library tab reads: the
          // old search use case answers from a source this build does not
          // have, and an empty picker is what that looked like.
          builder: (_) => CataloguePickerHost(
            browse: ServiceLocator.browseCatalogue,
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
}

Map<String, WidgetBuilder> get workoutsRoutes => {
      workoutDetail: (context) {
        // The argument is the assignment the client tapped, so the page shows
        // that session's exercises rather than whichever one is newest. Home passes
        // the id bare; the plan list passes it wrapped, and both have to open.
        final arguments = ModalRoute.of(context)?.settings.arguments;
        final assignmentId = arguments is WorkoutArgs
            ? arguments.assignmentId
            : arguments as String?;
        // The page owns its controller, not this builder: a builder runs again on
        // every router rebuild, and a cubit built here was a fresh, never-loaded
        // one handed to a page whose State was reused - an empty session with no
        // spinner and no error.
        return _WorkoutDetailRoute(
          assignmentId: assignmentId,
          source: ServiceLocator.workoutDetailSource,
        );
      },
      // The client app has no coach logging in to build a workout, so this route
      // opens the client's own builder, the same one the plan tab offers.
      workoutBuilder: _ownPlanBuilder,
      ownPlanBuilder: _ownPlanBuilder,
      // The session the server holds for today, with the coach it belongs to
      // and the exercises in it. Start opens that same assignment. The controller
      // lives in the widget's State, not in this builder: a builder that runs
      // again used to hand the page a cubit that had never loaded.
      pushDay: (context) => StableController<HomeCubit>(
            create: () => HomeCubit(ServiceLocator.loadHomeOverview)..load(),
            builder: (context, controller) {
              final overview = controller.state.overview;
              return PushDayScreen(
                controller: controller,
                // The play button opens the exercise itself, with the session it
                // belongs to, so the page can write the ticks for this assignment.
                onOpenExercise: (exercise) => context.push(exerciseDetail,
                    extra: ExerciseArgs(
                      // The name follows the page's language here too: opening the
                      // exercise from today's session showed the English catalogue
                      // name on an Arabic screen.
                      name: Localizations.localeOf(context).languageCode ==
                                  'ar' &&
                              (exercise.nameAr?.trim().isNotEmpty ?? false)
                          ? exercise.nameAr!.trim()
                          : exercise.name,
                      mediaUrl: exercise.mediaUrl,
                      mediaClipUrl: exercise.clipUrl,
                      targetMuscle: exercise.targetMuscle,
                      assignmentId: overview?.today?.assignmentId,
                      workoutExerciseId: exercise.id,
                      sets: exercise.sets,
                      reps: exercise.reps,
                    )),
              );
            },
          ),
      // One exercise screen, not two: /exercises opens the library grid the
      // Library tab opens, with the same card, chips and sheets. The list that
      // used to answer here (with its own EN/ع switch and a one-page cap) stays
      // in the tree untouched, reachable from nowhere until he says what to do
      // with it.
      exerciseBrowse: (context) => AllExercisesScreen(
            browse: ServiceLocator.browseCatalogue,
            favourites: ServiceLocator.favourites,
            filterValues: ServiceLocator.catalogueFilters,
            count: ServiceLocator.catalogueCount,
            onOpen: (exercise) => context.push(
              exerciseDetail,
              extra: ExerciseArgs(
                id: exercise.id,
                name: exercise.name,
                targetMuscle: exercise.targetMuscle,
                secondaryMuscles: exercise.secondaryMuscles,
                bodyPart: exercise.bodyPart,
                equipment: exercise.equipment,
                instructions: exercise.instructions,
                mediaUrl: exercise.mediaUrl,
                mediaClipUrl: exercise.mediaClipUrl,
              ),
            ),
          ),
      exerciseDetail: (context) {
        final args = RouteArgs.require<ExerciseArgs>(
            ModalRoute.of(context)?.settings.arguments);
        if (args == null) return const RouteErrorScreen(route: exerciseDetail);
        return EntryBarHost(
          entries: [
            NavEntry(AppLocalizations.of(context).navMuscleMap,
                () => context.push(muscleMap, extra: args)),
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
            // From the catalogue, the page can put the movement into a session
            // he is building; inside a session it is already in one.
            onAddToSession: args.id == null
                ? null
                : () => context.push(ownPlanBuilder, extra: [
                      OwnWorkoutItem(
                        name: args.name,
                        catalogueId: args.id,
                        stillUrl: args.mediaUrl,
                      ),
                    ]),
          ),
        );
      },
      // Parked, not deleted: ExercisePickerScreen - the picker's own list, with
      // its own rows and no paging - is what answered here before the library
      // grid could page. It stays in the tree, named here so it reads as parked
      // rather than orphaned, until he says whether to keep or drop it.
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

/// The session page, with its controller owned by this State.
///
/// The route builder runs again whenever the router rebuilds - every
/// navigation, every redirect, every refresh - and the page's State is reused
/// across those rebuilds. A cubit built in the builder was therefore a new
/// controller that had never loaded, and the page drew it: no session, no
/// spinner, no error. Built here, the controller is created once, the load the
/// page starts in initState is the only load it gets, and closing the page
/// closes it.
class _WorkoutDetailRoute extends StatefulWidget {
  const _WorkoutDetailRoute({required this.assignmentId, required this.source});

  /// The assignment the client tapped, or null when there is no id to open.
  final String? assignmentId;

  /// The read, or null when this build has no backend behind it.
  final ApiWorkoutDetailSource? source;

  @override
  State<_WorkoutDetailRoute> createState() => _WorkoutDetailRouteState();
}

class _WorkoutDetailRouteState extends State<_WorkoutDetailRoute> {
  late final WorkoutDetailCubit? _controller =
      widget.assignmentId == null || widget.source == null
          ? null
          : WorkoutDetailCubit(widget.source!, widget.assignmentId!);

  @override
  void dispose() {
    unawaited(_controller?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assignmentId = widget.assignmentId;
    final controller = _controller;
    return WorkoutDetailScreen(
      assignmentId: assignmentId ?? '',
      controller: controller,
      // The play button on a row opens that movement's own page with what the
      // coach prescribed, so the sets he ticks there are the same rows.
      onOpenExercise: (exercise) async {
        final arabic = Localizations.localeOf(context).languageCode == 'ar';
        await context.push(
          exerciseDetail,
          extra: ExerciseArgs(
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
        await controller?.load();
      },
    );
  }
}
