import 'package:get_it/get_it.dart';

import '../../../core/session/session_expiry.dart';
import '../data/coach_repository.dart';
import '../presentation/session_cubit.dart';

/// The auth feature's own registrations.
///
/// The gate used to build the session itself from the scope. It asks the
/// container now, so the app's one session is built in one place and a test can
/// hand in its own repository.
void registerAuthModule(GetIt getIt, {required CoachRepository repository}) {
  if (getIt.isRegistered<CoachRepository>()) getIt.unregister<CoachRepository>();
  getIt.registerSingleton<CoachRepository>(repository);

  if (getIt.isRegistered<SessionCubit>()) getIt.unregister<SessionCubit>();
  getIt.registerFactory<SessionCubit>(
    () => SessionCubit(getIt<CoachRepository>(),
        expired: SessionExpiry.instance.onExpired),
  );
}

/// The auth feature's container, the same one the rest of the app uses.
final GetIt authContainer = GetIt.instance;
