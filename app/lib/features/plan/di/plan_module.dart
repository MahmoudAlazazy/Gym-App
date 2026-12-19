import 'package:get_it/get_it.dart';

import '../../../core/di/service_locator.dart';
import '../domain/usecases/load_week_plan.dart';
import '../presentation/plan_cubit.dart';

/// The plan feature's own registrations.
///
/// The rest of the app still builds its use cases through the service locator;
/// the plan feature is moving onto the container one piece at a time, and this
/// is the piece that owns the cubit the plan tab and the week screen read.
void registerPlanModule(GetIt getIt) {
  _put<LoadWeekPlan>(getIt, ServiceLocator.loadWeekPlan);

  if (getIt.isRegistered<PlanCubit>()) getIt.unregister<PlanCubit>();
  getIt.registerFactory<PlanCubit>(
    () => PlanCubit(_of<LoadWeekPlan>(getIt)),
  );
}

/// The plan feature's one container.
final GetIt planContainer = GetIt.instance;

void _put<T extends Object>(GetIt getIt, T? value) {
  if (value == null) return;
  if (getIt.isRegistered<T>()) getIt.unregister<T>();
  getIt.registerSingleton<T>(value);
}

T? _of<T extends Object>(GetIt getIt) =>
    getIt.isRegistered<T>() ? getIt<T>() : null;
