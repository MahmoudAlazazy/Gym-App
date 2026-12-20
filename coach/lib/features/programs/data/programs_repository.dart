

import '../domain/training_program.dart';

/// The coach's programs: the title, the weeks, and the day grid.
abstract class ProgramsRepository {
  Future<List<TrainingProgram>> loadPrograms();

  Future<TrainingProgram> loadProgram(String id);

  /// Creates a program and returns its id.
  Future<String> createProgram({
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  });

  Future<void> updateProgram({
    required String id,
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  });

  /// Writes the grid for the weeks it is given and removes rows that are no
  /// longer part of it, so a day turned back into a rest day disappears.
  Future<void> saveDays(String programId, List<ProgramDay> days);

  Future<void> deleteProgram(String id);
}
