import '../../domain/entities/coach.dart';

/// What a coach directory source has to answer, whoever is behind it.
///
/// Read-only: the directory lists the coaches a client can open, and one coach
/// by id. Nothing in the app writes a coach.
abstract interface class CoachDataSource {
  Future<List<Coach>> listed(
      {String? query, String? specialty, int limit = 50});

  Future<Coach?> byId(String id);
}
