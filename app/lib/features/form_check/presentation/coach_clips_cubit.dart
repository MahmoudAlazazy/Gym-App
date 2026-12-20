import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/form_check_clip.dart';
import '../domain/usecases/form_check_usecases.dart';

/// The clips one client sent, as his coach sees them, in one immutable value.
class CoachClipsState {
  const CoachClipsState({
    this.clips = const [],
    this.clientId,
    this.playbackFailurePath,
    this.busy = false,
    this.failure,
  });

  const CoachClipsState.initial() : this();

  final List<CoachClip> clips;
  final String? clientId;

  /// Set when the newest playback link could not be made, usually because the
  /// file is no longer in the bucket.
  final String? playbackFailurePath;
  final bool busy;
  final Object? failure;
}

/// The list is asked for one client at a time, and the database decides what a
/// coach may read: the app never filters by coach on the client side, so a coach
/// cannot see another coach's client by changing a parameter.
class CoachClipsCubit extends Cubit<CoachClipsState> {
  CoachClipsCubit({this.load, this.signUrl, this.markWatched})
      : super(const CoachClipsState.initial());

  final LoadClientClips? load;
  final SignClipUrl? signUrl;
  final MarkClipWatched? markWatched;

  bool get isDemo => load == null;

  Future<void> loadFor(String clientId) async {
    emit(CoachClipsState(
        clips: state.clips,
        clientId: clientId,
        playbackFailurePath: state.playbackFailurePath));
    final useCase = load;
    if (useCase == null) return;
    try {
      final rows = await useCase(clientId);
      emit(CoachClipsState(
          clips: rows,
          clientId: clientId,
          playbackFailurePath: state.playbackFailurePath));
    } catch (e) {
      emit(CoachClipsState(
          clips: state.clips,
          clientId: clientId,
          playbackFailurePath: state.playbackFailurePath,
          failure: e));
    }
  }

  /// A short-lived link to play one clip, and the watch is recorded with it.
  Future<String> open(CoachClip clip) async {
    final sign = signUrl;
    if (sign == null) {
      throw StateError('No backend in this build.');
    }
    try {
      final url = await sign(clip.storagePath);
      var clips = state.clips;
      if (!clip.watched) {
        await markWatched?.call(clip.id);
        clips = [
          for (final c in state.clips)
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
      }
      emit(CoachClipsState(
          clips: clips, clientId: state.clientId, playbackFailurePath: null));
      return url;
    } catch (e) {
      // The row says the file is gone; the screen shows the reason the storage
      // layer gave, which is the only thing a coach can act on.
      emit(CoachClipsState(
          clips: state.clips,
          clientId: state.clientId,
          playbackFailurePath: clip.storagePath,
          failure: state.failure));
      rethrow;
    }
  }
}
