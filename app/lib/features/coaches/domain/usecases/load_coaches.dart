import '../entities/coach.dart';
import '../repositories/coach_directory_repository.dart';

/// The coaches a client sees, filtered by the search box and the specialty chip.
class LoadCoaches {
  const LoadCoaches(this._repository);

  final CoachDirectoryRepository _repository;

  Future<List<Coach>> call(
          {String? query, String? specialty, int limit = 50}) =>
      _repository.listed(query: query, specialty: specialty, limit: limit);
}

/// One coach's profile page.
class LoadCoach {
  const LoadCoach(this._repository);

  final CoachDirectoryRepository _repository;

  Future<Coach?> call(String id) => _repository.byId(id);
}
