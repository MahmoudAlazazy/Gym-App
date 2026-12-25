import 'package:flutter_bloc/flutter_bloc.dart';

/// What the player knows about one recorded note: how long it is, and whether it
/// is playing.
///
/// The player itself stays with the widget, because it owns an audio session and
/// has to be disposed with the bubble. What is here is the two things the bubble
/// draws.
class VoicePlaybackState {
  const VoicePlaybackState({this.length, this.playing = false});

  /// The clip's own length, once the player has read it.
  final Duration? length;

  final bool playing;

  VoicePlaybackState copyWith({Duration? length, bool? playing}) =>
      VoicePlaybackState(
        length: length ?? this.length,
        playing: playing ?? this.playing,
      );
}

class VoicePlaybackCubit extends Cubit<VoicePlaybackState> {
  VoicePlaybackCubit() : super(const VoicePlaybackState());

  /// A length only counts when it is a real one: a player that reports zero has
  /// not read the header yet.
  void lengthKnown(Duration length) {
    if (length <= Duration.zero || length == state.length) return;
    emit(state.copyWith(length: length));
  }

  void playingChanged(bool playing) {
    if (playing == state.playing) return;
    emit(state.copyWith(playing: playing));
  }
}
