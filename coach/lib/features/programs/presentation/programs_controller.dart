import '../../../core/state/controller.dart';
import '../data/programs_repository.dart';
import '../domain/training_program.dart';

/// The coach's programs.
class ProgramsController extends Controller {
  ProgramsController(this._repo);

  final ProgramsRepository _repo;

  List<TrainingProgram> _programs = const [];
  List<TrainingProgram> get programs => _programs;

  Future<void> load() async {
    await run(() async {
      _programs = await _repo.loadPrograms();
    });
  }

  Future<bool> delete(String id) async {
    final ok = await run(() async {
      await _repo.deleteProgram(id);
      _programs = _programs.where((p) => p.id != id).toList();
    });
    return ok;
  }
}
