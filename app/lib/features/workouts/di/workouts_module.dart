import 'package:get_it/get_it.dart';

import '../../../core/di/service_locator.dart';
import '../data/repositories/workout_detail_repository_impl.dart';
import '../domain/repositories/workout_detail_repository.dart';
import '../domain/usecases/load_workout_detail.dart';
import '../presentation/workout_detail_cubit.dart';

/// The workouts feature's own registrations.
///
/// The reader is the only thing that knows the API; the repository wraps it, the
/// use case answers with a Result, and the cubit the session page reads is built
/// here. A session belongs to one assignment, so it is built per assignment.
void registerWorkoutsModule(GetIt getIt) {
  final source = ServiceLocator.workoutDetailSource;
  if (source != null) {
    _put<WorkoutDetailRepository>(getIt, WorkoutDetailRepositoryImpl(source));
    _put<LoadWorkoutDetail>(
        getIt, LoadWorkoutDetail(getIt<WorkoutDetailRepository>()));
  }

  if (getIt.isRegistered<WorkoutDetailCubit>()) {
    getIt.unregister<WorkoutDetailCubit>();
  }
  getIt.registerFactoryParam<WorkoutDetailCubit, String, void>(
    (assignmentId, _) => WorkoutDetailCubit(
      getIt.isRegistered<LoadWorkoutDetail>()
          ? getIt<LoadWorkoutDetail>()
          : null,
      assignmentId,
    ),
  );
}

/// The workouts feature's one container.
final GetIt workoutsContainer = GetIt.instance;

void _put<T extends Object>(GetIt getIt, T? value) {
  if (value == null) return;
  if (getIt.isRegistered<T>()) getIt.unregister<T>();
  getIt.registerSingleton<T>(value);
}
