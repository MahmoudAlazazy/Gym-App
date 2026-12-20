import 'entities/food_hit.dart';

/// Searching the club's food catalogue. The screen depends on this contract;
/// the HTTP implementation lives in the data layer.
abstract class FoodSearchSource {
  Future<List<FoodHit>> call(String query, {int limit});
}
