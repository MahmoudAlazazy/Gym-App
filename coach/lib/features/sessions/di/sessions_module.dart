import 'package:get_it/get_it.dart';

import '../data/assignments_repository.dart';
import '../data/sessions_repository.dart';
import '../presentation/sessions_cubit.dart';

/// The sessions feature's own registrations.
void registerSessionsModule(
  GetIt getIt, {
  required SessionsRepository repository,
  required AssignmentsRepository assignments,
}) {
  if (getIt.isRegistered<SessionsCubit>()) getIt.unregister<SessionsCubit>();
  if (getIt.isRegistered<AssignmentsRepository>()) getIt.unregister<AssignmentsRepository>();
  getIt.registerSingleton<AssignmentsRepository>(assignments);
  getIt.registerFactory<SessionsCubit>(() => SessionsCubit(repository));
}

/// The sessions feature's own container: its own instance, not the global one.
final GetIt sessionsContainer = GetIt.asNewInstance();
