import 'package:flutter_bloc/flutter_bloc.dart';

/// The clip on a form check, and the answer being typed under it.
///
/// The player and the text field stay with the widget, because the player owns a
/// surface and the field owns a cursor. What is here is whether the clip opened,
/// whether it is playing, and what has been typed so far.
class FormCheckPlayerState {
  const FormCheckPlayerState({
    this.ready = false,
    this.failed = false,
    this.playing = false,
    this.draft = '',
  });

  final bool ready;
  final bool failed;
  final bool playing;

  /// The answer as it is being written, so the send button knows whether there
  /// is anything to send.
  final String draft;

  FormCheckPlayerState copyWith({
    bool? ready,
    bool? failed,
    bool? playing,
    String? draft,
  }) =>
      FormCheckPlayerState(
        ready: ready ?? this.ready,
        failed: failed ?? this.failed,
        playing: playing ?? this.playing,
        draft: draft ?? this.draft,
      );
}

class FormCheckPlayerCubit extends Cubit<FormCheckPlayerState> {
  FormCheckPlayerCubit({String draft = ''})
      : super(FormCheckPlayerState(draft: draft));

  void videoReady() => emit(state.copyWith(ready: true, failed: false));

  void videoFailed() => emit(state.copyWith(failed: true, ready: false));

  void setPlaying(bool playing) => emit(state.copyWith(playing: playing));

  /// Nothing changed is not something to redraw.
  void draftChanged(String draft) {
    if (draft == state.draft) return;
    emit(state.copyWith(draft: draft));
  }
}
