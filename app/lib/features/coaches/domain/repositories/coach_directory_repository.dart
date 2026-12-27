import '../entities/coach.dart';

/// The coach directory: who a client can browse and subscribe to.
abstract class CoachDirectoryRepository {
  Future<List<Coach>> listed({String? query, String? specialty, int limit});

  Future<Coach?> byId(String id);
}
