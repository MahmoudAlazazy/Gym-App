// The router hands every screen its own arguments.
//
// The route table is a map of builders, and a builder reads its argument from
// `ModalRoute.of(context).settings.arguments`. Built with the router's own
// context, that reads the arguments of the route underneath instead: the
// exercise page opened from the library found no exercise and the guard showed,
// and a session opened with no assignment. These two walks are the paths a
// person actually taps, so they stay covered.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app/core/ui/navigation/app_router.dart';
import 'package:gym_app/core/ui/navigation/args.dart';
import 'package:gym_app/core/ui/navigation/route_error_screen.dart';
import 'package:gym_app/core/ui/navigation/route_paths.dart' as paths;
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_filters.dart';
import 'package:gym_app/features/catalogue/domain/repositories/catalogue_repository.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_detail_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

class _Catalogue implements CatalogueRepository {
  @override
  Future<List<CatalogueExercise>> browse(
          {String query = '',
          String? bodyPart,
          String? equipment,
          String? target,
          int limit = 50,
          int page = 1}) async =>
      const [
        CatalogueExercise(
            id: 'ex-1',
            name: 'barbell bench press',
            bodyPart: 'chest',
            equipment: 'barbell'),
        CatalogueExercise(
            id: 'ex-2',
            name: 'lat pulldown',
            bodyPart: 'back',
            equipment: 'cable'),
      ];

  @override
  Future<CatalogueExercise?> byId(String id) async => null;
  @override
  Future<int> count(
      {String query = '',
      String? bodyPart,
      String? equipment,
      String? target}) async =>
      (await browse(query: query, bodyPart: bodyPart, equipment: equipment))
          .length;


  @override
  Future<CatalogueFilters> filters() async => const CatalogueFilters();
}

Widget _app(GoRouter router) => MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    );

void main() {
  testWidgets('a library card opens the exercise it names', (tester) async {
    final router = GoRouter(
      initialLocation: paths.library,
      routes: [
        GoRoute(
          path: paths.library,
          builder: (context, state) => AllExercisesScreen(
            browse: BrowseCatalogue(_Catalogue()),
            favourites: null,
            // The argument the app's library tab and library route pass.
            onOpen: (exercise) => context.push(paths.exerciseDetail,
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
                )),
          ),
        ),
        ...appRouteEntries(),
      ],
    );

    await tester.pumpWidget(_app(router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('barbell bench press').first);
    await tester.pumpAndSettle();

    expect(find.byType(RouteErrorScreen), findsNothing);
    expect(find.byType(ExerciseDetailScreen), findsOneWidget);
  });

  testWidgets('a session card opens the assignment it carries', (tester) async {
    const id = 'd0b00c43-d929-4af3-aad5-ef6b9d394582';
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(
          path: '/start',
          builder: (context, state) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => context.push(paths.workoutDetail,
                    extra: const WorkoutArgs(id)),
                child: const Text('open session'),
              ),
            ),
          ),
        ),
        ...appRouteEntries(),
      ],
    );

    await tester.pumpWidget(_app(router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open session'));
    await tester.pumpAndSettle();

    final screen =
        tester.widget<WorkoutDetailScreen>(find.byType(WorkoutDetailScreen));
    expect(find.byType(RouteErrorScreen), findsNothing);
    expect(screen.assignmentId, id);
  });
}
