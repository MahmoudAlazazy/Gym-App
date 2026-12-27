import 'package:get_it/get_it.dart';

import '../data/barcode_lookup.dart';
import '../data/meals_repository.dart';
import '../presentation/meals_cubit.dart';

/// The meal library's own registrations.
void registerMealsModule(
  GetIt getIt, {
  required MealsRepository repository,
  required BarcodeLookup barcode,
}) {
  if (getIt.isRegistered<MealsCubit>()) getIt.unregister<MealsCubit>();
  if (getIt.isRegistered<MealsRepository>()) getIt.unregister<MealsRepository>();
  if (getIt.isRegistered<BarcodeLookup>()) getIt.unregister<BarcodeLookup>();
  // The repository and the barcode lookup are here so the screens that need
  // them ask their own feature's container, not the scope above them.
  getIt.registerSingleton<MealsRepository>(repository);
  getIt.registerSingleton<BarcodeLookup>(barcode);
  getIt.registerFactory<MealsCubit>(() => MealsCubit(repository));
}

/// The meals feature's own container: its own instance, not the global one.
final GetIt mealsContainer = GetIt.asNewInstance();
