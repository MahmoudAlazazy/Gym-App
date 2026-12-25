import 'package:get_it/get_it.dart';

import '../../coach_ai_analysis/domain/analysis_repository.dart';
import '../data/form_checks_repository.dart';
import '../presentation/form_checks_cubit.dart';

/// The form-checks feature's own registrations.
///
/// A build on the demo backend has no clips repository, so nothing is registered
/// and the screens keep their "needs the server" state.
void registerFormChecksModule(
  GetIt getIt, {
  FormChecksRepository? repository,
  AnalysisRepository? analysis,
}) {
  if (getIt.isRegistered<FormChecksCubit>()) getIt.unregister<FormChecksCubit>();
  if (getIt.isRegistered<AnalysisRepository>()) getIt.unregister<AnalysisRepository>();
  if (analysis != null) getIt.registerSingleton<AnalysisRepository>(analysis);
  if (repository == null) return;
  getIt.registerFactory<FormChecksCubit>(() => FormChecksCubit(repository));
}

/// The analysis repository when this build has one, null on the demo wiring.
AnalysisRepository? analysisRepositoryOrNull() =>
    formChecksContainer.isRegistered<AnalysisRepository>()
        ? formChecksContainer<AnalysisRepository>()
        : null;

/// The clips cubit when this build has a repository, null when it does not.
FormChecksCubit? formChecksCubitOrNull() =>
    formChecksContainer.isRegistered<FormChecksCubit>()
        ? formChecksContainer<FormChecksCubit>()
        : null;

/// The form-checks feature's own container: its own instance, not the global one.
final GetIt formChecksContainer = GetIt.asNewInstance();
