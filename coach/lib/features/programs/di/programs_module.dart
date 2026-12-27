import 'package:get_it/get_it.dart';

import '../../catalogue/data/catalogue_repository.dart';
import '../../sessions/data/sessions_repository.dart';
import '../data/programs_repository.dart';
import '../domain/program_saver.dart';
import '../presentation/program_editor_cubit.dart';
import '../presentation/programs_cubit.dart';

/// The programs feature's own registrations.
void registerProgramsModule(
  GetIt getIt, {
  required ProgramsRepository repository,
  required SessionsRepository sessions,
  CatalogueRepository? catalogue,
}) {
  if (getIt.isRegistered<ProgramsCubit>()) getIt.unregister<ProgramsCubit>();
  getIt.registerFactory<ProgramsCubit>(() => ProgramsCubit(repository));

  if (getIt.isRegistered<ProgramEditorCubit>()) getIt.unregister<ProgramEditorCubit>();
  getIt.registerFactory<ProgramEditorCubit>(
    () => ProgramEditorCubit(programs: repository, sessions: sessions),
  );

  if (getIt.isRegistered<ProgramSaver>()) getIt.unregister<ProgramSaver>();
  getIt.registerFactory<ProgramSaver>(
    () => ProgramSaver(programs: repository, sessions: sessions),
  );

  if (getIt.isRegistered<CatalogueRepository>()) getIt.unregister<CatalogueRepository>();
  if (catalogue != null) getIt.registerSingleton<CatalogueRepository>(catalogue);
}

/// The exercise catalogue when this build has one, null on the demo wiring.
CatalogueRepository? catalogueOrNull() => programsContainer.isRegistered<CatalogueRepository>()
    ? programsContainer<CatalogueRepository>()
    : null;

/// The programs feature's own container: its own instance, not the global one.
final GetIt programsContainer = GetIt.asNewInstance();
