// The catalogue routes.

import '../nav_support.dart';

import 'package:go_router/go_router.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get catalogueRoutes => {
      // The exercise library: search and the muscle chips ask the server, and a row
      // opens the exercise page that is already shipped, with the same argument the
      // browse screen passes so the page cannot tell which list opened it.
      library: (context) => AllExercisesScreen(
            browse: ServiceLocator.browseCatalogue,
            favourites: ServiceLocator.favourites,
            filterValues: ServiceLocator.catalogueFilters,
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
    };
