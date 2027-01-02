import '../../domain/entities/program_summary.dart';

abstract class ProgramCatalogueDataSource {
  Future<ProgramPage> browse({
    String query,
    String? level,
    String? equipment,
    String? goal,
    int page,
    int limit,
  });
}
