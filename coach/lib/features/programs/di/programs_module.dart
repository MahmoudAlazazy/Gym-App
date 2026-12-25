import 'package:get_it/get_it.dart';

import '../../sessions/data/sessions_repository.dart';
import '../data/programs_repository.dart';
import '../presentation/program_editor_cubit.dart';
import '../presentation/programs_cubit.dart';

/// The programs feature's own registrations.
void registerProgramsModule(
  GetIt getIt, {
  required ProgramsRepository repository,
  required SessionsRepository sessions,
}) {
  if (getIt.isRegistered<ProgramsCubit>()) getIt.unregister<ProgramsCubit>();
  getIt.registerFactory<ProgramsCubit>(() => ProgramsCubit(repository));

  if (getIt.isRegistered<ProgramEditorCubit>()) getIt.unregister<ProgramEditorCubit>();
  getIt.registerFactory<ProgramEditorCubit>(
    () => ProgramEditorCubit(programs: repository, sessions: sessions),
  );
}

/// The programs feature's own container: its own instance, not the global one.
final GetIt programsContainer = GetIt.asNewInstance();
