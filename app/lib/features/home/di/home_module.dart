import 'package:get_it/get_it.dart';

import '../../../core/di/service_locator.dart';
import '../domain/usecases/load_home_overview.dart';
import '../presentation/home_cubit.dart';

/// The home feature's own registrations.
///
/// The rest of the app still builds its use cases through the service locator;
/// the home feature is moving onto the container one piece at a time, and this
/// is the piece that owns the cubit the dashboard and the day it opens read.
void registerHomeModule(GetIt getIt) {
  _put<LoadHomeOverview>(getIt, ServiceLocator.loadHomeOverview);

  if (getIt.isRegistered<HomeCubit>()) getIt.unregister<HomeCubit>();
  getIt.registerFactory<HomeCubit>(
    () => HomeCubit(_of<LoadHomeOverview>(getIt)),
  );
}

/// The home feature's one container.
final GetIt homeContainer = GetIt.instance;

void _put<T extends Object>(GetIt getIt, T? value) {
  if (value == null) return;
  if (getIt.isRegistered<T>()) getIt.unregister<T>();
  getIt.registerSingleton<T>(value);
}

T? _of<T extends Object>(GetIt getIt) =>
    getIt.isRegistered<T>() ? getIt<T>() : null;
