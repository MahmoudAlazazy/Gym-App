import 'package:flutter_bloc/flutter_bloc.dart';

/// The player's own chrome: whether the clip is up, where it is, and the three
/// switches beside it.
///
/// The player itself stays with the widget, because it owns a surface and has
/// to be disposed with the screen. What is here is everything drawn around it.
class PlayerChromeState {
  const PlayerChromeState({
    this.ready = false,
    this.failed = false,
    this.overlayOn = true,
    this.fullscreen = false,
    this.speed = 1,
    this.position = Duration.zero,
    this.playing = false,
  });

  final bool ready;
  final bool failed;

  /// The pose skeleton over the frame.
  final bool overlayOn;

  final bool fullscreen;
  final double speed;
  final Duration position;
  final bool playing;

  PlayerChromeState copyWith({
    bool? ready,
    bool? failed,
    bool? overlayOn,
    bool? fullscreen,
    double? speed,
    Duration? position,
    bool? playing,
  }) =>
      PlayerChromeState(
        ready: ready ?? this.ready,
        failed: failed ?? this.failed,
        overlayOn: overlayOn ?? this.overlayOn,
        fullscreen: fullscreen ?? this.fullscreen,
        speed: speed ?? this.speed,
        position: position ?? this.position,
        playing: playing ?? this.playing,
      );
}

class PlayerChromeCubit extends Cubit<PlayerChromeState> {
  PlayerChromeCubit() : super(const PlayerChromeState());

  void videoReady() => emit(state.copyWith(ready: true, failed: false));

  void videoFailed() => emit(state.copyWith(failed: true, ready: false));

  /// A frame went by. The position only changes when the player's own does, so a
  /// tick that repeats the last one is dropped.
  void tick(Duration position) {
    if (position == state.position) return;
    emit(state.copyWith(position: position));
  }

  void seeked(Duration position) => emit(state.copyWith(position: position));

  void toggleOverlay() => emit(state.copyWith(overlayOn: !state.overlayOn));

  void enterFullscreen() => emit(state.copyWith(fullscreen: true));

  void exitFullscreen() => emit(state.copyWith(fullscreen: false));

  /// Half speed or normal, and back.
  double toggleSpeed() {
    final next = state.speed == 1 ? 0.5 : 1.0;
    emit(state.copyWith(speed: next));
    return next;
  }

  void setPlaying(bool playing) => emit(state.copyWith(playing: playing));
}
