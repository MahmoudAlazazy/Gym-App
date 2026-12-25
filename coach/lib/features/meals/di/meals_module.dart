import 'package:get_it/get_it.dart';

import '../data/meals_repository.dart';
import '../presentation/meals_cubit.dart';

/// The meal library's own registrations.
void registerMealsModule(GetIt getIt, {required MealsRepository repository}) {
  if (getIt.isRegistered<MealsCubit>()) getIt.unregister<MealsCubit>();
  getIt.registerFactory<MealsCubit>(() => MealsCubit(repository));
}

/// The meals feature's own container: its own instance, not the global one.
final GetIt mealsContainer = GetIt.asNewInstance();
