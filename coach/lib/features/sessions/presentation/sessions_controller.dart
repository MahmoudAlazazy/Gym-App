import '../../../core/state/controller.dart';
import '../data/sessions_repository.dart';
import '../domain/coach_session.dart';

/// The coach's sessions.
class SessionsController extends Controller {
  SessionsController(this._repo);

  final SessionsRepository _repo;

  List<CoachSession> _sessions = const [];
  List<CoachSession> get sessions => _sessions;

  Future<void> load() async {
    await run(() async {
      _sessions = await _repo.loadSessions();
    });
  }

  Future<bool> delete(String id) async {
    final ok = await run(() async {
      await _repo.deleteSession(id);
      _sessions = _sessions.where((s) => s.id != id).toList();
    });
    return ok;
  }
}
