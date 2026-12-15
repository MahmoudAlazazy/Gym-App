import '../../../core/state/controller.dart';
import '../data/form_checks_repository.dart';
import '../domain/form_check.dart';

/// The clips waiting on this coach, and the answer he writes on one.
class FormChecksController extends Controller {
  FormChecksController(this._repo);

  final FormChecksRepository _repo;

  List<FormCheck> _checks = const [];
  bool _sent = false;

  List<FormCheck> get checks => _checks;

  /// The ones that still need him. The home screen counts the same number, so
  /// the two cannot disagree.
  List<FormCheck> get waiting => _checks.where((c) => !c.isAnswered).toList();

  /// True after an answer the server accepted, until the next one.
  bool get sent => _sent;

  FormCheck? byId(String id) {
    for (final check in _checks) {
      if (check.id == id) return check;
    }
    return null;
  }

  Future<void> load() async {
    await run(() async {
      _checks = await _repo.load();
    });
  }

  Future<void> reload() => load();

  /// Opening a clip is not an error if the mark fails: he has still seen it,
  /// and the answer is what matters.
  Future<void> watched(String id) async {
    final check = byId(id);
    if (check == null || check.isWatched) return;
    try {
      await _repo.markWatched(id);
    } catch (_) {
      return;
    }
    _checks = [
      for (final c in _checks)
        if (c.id == id)
          FormCheck(
            id: c.id,
            clientId: c.clientId,
            clientName: c.clientName,
            exercise: c.exercise,
            videoUrl: c.videoUrl,
            note: c.note,
            status: c.status,
            reply: c.reply,
            repliedAt: c.repliedAt,
            createdAt: c.createdAt,
            durationSeconds: c.durationSeconds,
            watchedAt: c.watchedAt ?? DateTime.now(),
          )
        else
          c,
    ];
    notifyListeners();
  }

  Future<bool> answer({required String id, required String body}) async {
    _sent = false;
    final ok = await run(() async {
      await _repo.reply(id: id, body: body);
      _checks = await _repo.load();
    });
    _sent = ok;
    notifyListeners();
    return ok;
  }

  void clearSent() {
    if (!_sent) return;
    _sent = false;
    notifyListeners();
  }
}
