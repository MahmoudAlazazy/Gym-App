import 'package:get_it/get_it.dart';

import '../../../core/di/service_locator.dart';
import '../domain/repositories/water_repository.dart';
import '../domain/usecases/water_usecases.dart';
import '../presentation/water_cubit.dart';

/// The water card's own registrations. The reader is the only thing that knows
/// the API; the repository wraps it and the use cases answer with a Result.
void registerWaterModule(GetIt getIt) {
  final reader = ServiceLocator.waterRepository;
  if (reader != null) {
    _put<WaterRepository>(getIt, reader);
    _put<ReadWaterDay>(getIt, ReadWaterDay(getIt<WaterRepository>()));
    _put<SetWaterCups>(getIt, SetWaterCups(getIt<WaterRepository>()));
  }

  if (getIt.isRegistered<WaterCubit>()) getIt.unregister<WaterCubit>();
  getIt.registerFactory<WaterCubit>(
    () => WaterCubit(
      read: _of<ReadWaterDay>(getIt),
      setCups: _of<SetWaterCups>(getIt),
    ),
  );
}

/// The water card's one container.
final GetIt waterContainer = GetIt.instance;

/// The card's cubit, or null when the modules were never registered - a capture
/// that draws the page without a session, where the card stays out of the way.
WaterCubit? waterCubitFrom(GetIt container) =>
    container.isRegistered<WaterCubit>() ? container<WaterCubit>() : null;

void _put<T extends Object>(GetIt getIt, T? value) {
  if (value == null) return;
  if (getIt.isRegistered<T>()) getIt.unregister<T>();
  getIt.registerSingleton<T>(value);
}

T? _of<T extends Object>(GetIt getIt) =>
    getIt.isRegistered<T>() ? getIt<T>() : null;
