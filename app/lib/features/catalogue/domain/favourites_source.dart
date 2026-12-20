/// The client's saved exercises. The screen depends on this contract; the HTTP
/// implementation lives in the data layer.
abstract class FavouritesSource {
  Future<Set<String>> ids();
  Future<void> add(String exerciseId);
  Future<void> remove(String exerciseId);
}
