import 'package:get_it/get_it.dart';

import '../../coach_onboarding/data/coach_application_repository.dart';
import '../data/coach_repository.dart';
import '../presentation/session_cubit.dart';

/// The auth feature's own registrations.
///
/// The gate used to build the session itself from the scope. It asks this
/// container now, so the app's one session is built in one place and a test can
/// hand in its own repository.
void registerAuthModule(
  GetIt getIt, {
  required CoachRepository repository,
  required Stream<void> expired,
  CoachApplicationRepository? application,
}) {
  if (getIt.isRegistered<CoachRepository>()) getIt.unregister<CoachRepository>();
  getIt.registerSingleton<CoachRepository>(repository);

  if (getIt.isRegistered<CoachApplicationRepository>()) {
    getIt.unregister<CoachApplicationRepository>();
  }
  if (application != null) {
    getIt.registerSingleton<CoachApplicationRepository>(application);
  }

  if (getIt.isRegistered<SessionCubit>()) getIt.unregister<SessionCubit>();
  getIt.registerFactory<SessionCubit>(
    () => SessionCubit(getIt<CoachRepository>(), expired: expired),
  );
}

/// The auth feature's own container.
///
/// Its own instance, not [GetIt.instance]: nothing outside auth can read what
/// auth registers, so a feature's registrations cannot become another feature's
/// hidden dependency.
final GetIt authContainer = GetIt.asNewInstance();
