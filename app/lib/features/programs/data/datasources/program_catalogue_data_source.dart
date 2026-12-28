import '../../domain/entities/program_summary.dart';

abstract class ProgramCatalogueDataSource {
  Future<ProgramPage> browse({
    String query,
    String? level,
    String? equipment,
    int page,
    int limit,
  });
}
