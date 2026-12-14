import '../../../core/state/controller.dart';
import '../domain/entities/form_check_clip.dart';
import '../domain/usecases/form_check_usecases.dart';

/// The clips one client sent, as his coach sees them.
///
/// The list is asked for one client at a time, and the database decides what a
/// coach may read: the app never filters by coach on the client side, so a coach
/// cannot see another coach's client by changing a parameter.
class CoachClipsController extends Controller {
  CoachClipsController({this.load, this.signUrl, this.markWatched});

  final LoadClientClips? load;
  final SignClipUrl? signUrl;
  final MarkClipWatched? markWatched;

  List<CoachClip> _clips = const [];
  String? _clientId;

  /// Set when the newest playback link could not be made, usually because the
  /// file is no longer in the bucket.
  String? _playbackFailurePath;

  List<CoachClip> get clips => _clips;
  bool get isDemo => load == null;
  String? get clientId => _clientId;

  /// The path whose file could not be opened, so the row can say the file is
  /// gone instead of showing a dead player.
  String? get playbackFailurePath => _playbackFailurePath;

  Future<void> loadFor(String clientId) async {
    _clientId = clientId;
    final useCase = load;
    if (useCase == null) return;
    await run(() async {
      _clips = await useCase(clientId);
    });
  }

  /// A short-lived link to play one clip, and the watch is recorded with it.
  Future<String> open(CoachClip clip) async {
    final sign = signUrl;
    if (sign == null) {
      throw StateError('No backend in this build.');
    }
    try {
      final url = await sign(clip.storagePath);
      _playbackFailurePath = null;
      if (!clip.watched) {
        await markWatched?.call(clip.id);
        _clips = [
          for (final c in _clips)
            c.id == clip.id
                ? CoachClip(
                    id: c.id,
                    clientId: c.clientId,
                    exerciseName: c.exerciseName,
                    storagePath: c.storagePath,
                    recordedAt: c.recordedAt,
                    durationSeconds: c.durationSeconds,
                    note: c.note,
                    watchedAt: DateTime.now(),
                  )
                : c,
        ];
        notifyListeners();
      }
      return url;
    } catch (e) {
      // The row says the file is gone; the screen shows the reason the storage
      // layer gave, which is the only thing a coach can act on.
      _playbackFailurePath = clip.storagePath;
      notifyListeners();
      rethrow;
    }
  }
}
