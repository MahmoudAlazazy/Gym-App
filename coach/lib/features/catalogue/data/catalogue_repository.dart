import '../domain/catalogue_exercise.dart';

/// One page of the exercise catalogue, with the server's own total so a search
/// can say how many rows it found instead of guessing from the page.
class CataloguePage {
  const CataloguePage({required this.items, required this.total});

  final List<CatalogueExercise> items;
  final int total;
}

/// Reads the exercises a coach can put in a session.
abstract class CatalogueRepository {
  Future<CataloguePage> loadExercises({
    String query = '',
    String? bodyPart,
    int limit = 40,
    int offset = 0,
  });
}
