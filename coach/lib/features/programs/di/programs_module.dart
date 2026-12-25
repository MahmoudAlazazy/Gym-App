import 'package:get_it/get_it.dart';

import '../data/programs_repository.dart';
import '../presentation/programs_cubit.dart';

/// The programs feature's own registrations.
void registerProgramsModule(GetIt getIt, {required ProgramsRepository repository}) {
  if (getIt.isRegistered<ProgramsCubit>()) getIt.unregister<ProgramsCubit>();
  getIt.registerFactory<ProgramsCubit>(() => ProgramsCubit(repository));
}

/// The programs feature's own container: its own instance, not the global one.
final GetIt programsContainer = GetIt.asNewInstance();
