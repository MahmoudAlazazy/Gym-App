import 'dart:typed_data';

import '../../../core/state/controller.dart';
import '../data/meals_repository.dart';
import '../domain/coach_meal.dart';

/// The coach's meal library: the list, the search, and the photo cache so a
/// thumbnail is not re-signed on every rebuild.
class MealsController extends Controller {
  MealsController(this._repo);

  final MealsRepository _repo;

  List<CoachMeal> _meals = const [];
  final Map<String, String?> _photoUrls = {};
  String _query = '';

  List<CoachMeal> get meals => _meals;
  String get query => _query;
  String? photoUrl(String path) => _photoUrls[path];

  void search(String value) {
    if (value == _query) return;
    _query = value;
    notifyListeners();
  }

  Future<void> load() async {
    await run(() async {
      _meals = await _repo.loadMeals(query: _query);
      await _resolvePhotos();
    });
  }

  Future<void> reload() => load();

  Future<bool> delete(String id) async {
    final ok = await run(() async {
      await _repo.deleteMeal(id);
      _meals = _meals.where((m) => m.id != id).toList();
    });
    return ok;
  }

  Future<bool> save(CoachMealDraft draft) async {
    final ok = await run(() async {
      await _repo.saveMeal(draft);
      _meals = await _repo.loadMeals(query: _query);
      await _resolvePhotos();
    });
    return ok;
  }

  Future<String> uploadPhoto({required Uint8List bytes, required String extension}) =>
      _repo.uploadPhoto(bytes: bytes, extension: extension);

  Future<void> _resolvePhotos() async {
    for (final meal in _meals) {
      final path = meal.photoPath;
      if (path == null || path.isEmpty) continue;
      if (_photoUrls.containsKey(path)) continue;
      _photoUrls[path] = await _repo.photoUrl(path);
    }
  }
}
