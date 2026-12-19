// The capture harnesses open a session the way the app does: through the use
// case, with the reader wrapped in the repository. A capture that built the
// cubit from a data source directly would be proving a path the app does not
// have.
import 'package:gym_app/features/workouts/data/datasources/api_workout_detail_source.dart';
import 'package:gym_app/features/workouts/data/repositories/workout_detail_repository_impl.dart';
import 'package:gym_app/features/workouts/domain/usecases/load_workout_detail.dart';
import 'package:gym_app/features/workouts/presentation/workout_detail_cubit.dart';

WorkoutDetailCubit workoutDetailFor(
    ApiWorkoutDetailSource? source, String assignmentId) {
  return WorkoutDetailCubit(
    source == null ? null : LoadWorkoutDetail(WorkoutDetailRepositoryImpl(source)),
    assignmentId,
  );
}
