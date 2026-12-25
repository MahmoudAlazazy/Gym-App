import 'package:get_it/get_it.dart';

import '../data/sessions_repository.dart';
import '../presentation/sessions_cubit.dart';

/// The sessions feature's own registrations.
void registerSessionsModule(GetIt getIt, {required SessionsRepository repository}) {
  if (getIt.isRegistered<SessionsCubit>()) getIt.unregister<SessionsCubit>();
  getIt.registerFactory<SessionsCubit>(() => SessionsCubit(repository));
}

/// The sessions feature's own container: its own instance, not the global one.
final GetIt sessionsContainer = GetIt.asNewInstance();
