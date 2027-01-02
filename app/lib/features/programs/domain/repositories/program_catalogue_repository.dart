import '../entities/program_summary.dart';

/// The club's ready-made programs. Reference data: read by everyone, written by
/// nobody from the app.
abstract interface class ProgramCatalogueRepository {
  /// Rows for the chosen [level] and [equipment], with [query] matched against
  /// the title and the split. The two filters narrow one list.
  Future<ProgramPage> browse({
    String query = '',
    String? level,
    String? equipment,
    String? goal,
    int page = 1,
    int limit = 50,
  });
}
