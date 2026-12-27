import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// A voice note being recorded: whether the microphone is running, and how long
/// it has been running for.
///
/// The recorder itself stays with the widget, because it owns a file and has to
/// be disposed with the screen. What is here is the clock beside it.
class VoiceNoteState {
  const VoiceNoteState({this.recording = false, this.seconds = 0});

  final bool recording;
  final int seconds;

  VoiceNoteState copyWith({bool? recording, int? seconds}) =>
      VoiceNoteState(
        recording: recording ?? this.recording,
        seconds: seconds ?? this.seconds,
      );
}

class VoiceNoteCubit extends Cubit<VoiceNoteState> {
  VoiceNoteCubit({this.tick = const Duration(seconds: 1)}) : super(const VoiceNoteState());

  /// How often the clock beside the note counts up.
  final Duration tick;

  Timer? _timer;

  /// The microphone started. The clock starts at zero and counts up.
  void start() {
    _timer?.cancel();
    emit(const VoiceNoteState(recording: true));
    _timer = Timer.periodic(tick, (_) => emit(state.copyWith(seconds: state.seconds + 1)));
  }

  /// The note was thrown away: the clock stops and goes back to zero.
  void cancel() {
    _timer?.cancel();
    _timer = null;
    emit(const VoiceNoteState());
  }

  /// The note was sent: the clock stops, and the length it reached is returned
  /// so the message can carry it.
  int stop() {
    _timer?.cancel();
    _timer = null;
    final seconds = state.seconds;
    emit(const VoiceNoteState());
    return seconds;
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    return super.close();
  }
}
