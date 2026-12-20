import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/services/document_picker.dart';
import '../domain/entities/form_check_clip.dart';
import '../domain/usecases/form_check_usecases.dart';

/// One clip being sent, as one immutable value.
class FormCheckSendState {
  const FormCheckSendState({
    this.clip,
    this.uploadedPath,
    this.sent,
    this.exerciseName = '',
    this.note = '',
    this.durationSeconds,
    this.busy = false,
    this.failure,
  });

  const FormCheckSendState.initial() : this();

  final PickedDocument? clip;

  /// The path of a file already in the bucket. Non-null means a retry only has
  /// to write the row.
  final String? uploadedPath;
  final FormCheckClip? sent;
  final String exerciseName;
  final String note;
  final int? durationSeconds;
  final bool busy;
  final Object? failure;

  FormCheckSendState copyWith({
    PickedDocument? clip,
    String? uploadedPath,
    bool clearUploadedPath = false,
    FormCheckClip? sent,
    String? exerciseName,
    String? note,
    int? durationSeconds,
    bool clearDuration = false,
    bool? busy,
    Object? failure,
    bool clearFailure = false,
  }) =>
      FormCheckSendState(
        clip: clip ?? this.clip,
        uploadedPath:
            clearUploadedPath ? null : (uploadedPath ?? this.uploadedPath),
        sent: sent ?? this.sent,
        exerciseName: exerciseName ?? this.exerciseName,
        note: note ?? this.note,
        durationSeconds:
            clearDuration ? null : (durationSeconds ?? this.durationSeconds),
        busy: busy ?? this.busy,
        failure: clearFailure ? null : (failure ?? this.failure),
      );
}

/// Sending one clip to the coach, in the two steps the database needs.
///
/// The upload and the row are separate so a retry is safe. Once the file is in
/// the bucket its path is kept: if the row insert fails, pressing send again
/// writes the row and uploads nothing, so one clip can never become two rows or
/// two files. Choosing a different clip clears the stored path, because that is
/// a different file.
class FormCheckSendCubit extends Cubit<FormCheckSendState> {
  FormCheckSendCubit({this.upload, this.save})
      : super(const FormCheckSendState.initial());

  final UploadFormCheckClip? upload;
  final SaveFormCheckClip? save;

  /// True when the app is running without a backend, which the screen must say
  /// rather than pretend the clip was sent.
  bool get isDemo => upload == null || save == null;

  PickedDocument? get clip => state.clip;
  String? get uploadedPath => state.uploadedPath;
  bool get fileIsStored => state.uploadedPath != null;
  FormCheckClip? get sent => state.sent;
  bool get busy => state.busy;
  Object? get failure => state.failure;

  bool get canSend =>
      state.clip != null &&
      state.exerciseName.trim().isNotEmpty &&
      !state.busy &&
      !isDemo;

  /// Records the clip the client chose. [durationSeconds] comes from the file
  /// itself when the player could read it, and stays null when it could not.
  void chooseClip(PickedDocument clip, {int? durationSeconds}) {
    emit(FormCheckSendState(
      clip: clip,
      durationSeconds: durationSeconds,
      exerciseName: state.exerciseName,
      note: state.note,
    ));
  }

  void clearClip() {
    emit(FormCheckSendState(
      exerciseName: state.exerciseName,
      note: state.note,
    ));
  }

  void setExerciseName(String value) => emit(state.copyWith(exerciseName: value));

  void setNote(String value) => emit(state.copyWith(note: value));

  /// Uploads if it has not already, then writes the row.
  ///
  /// Returns true when the row exists. On failure [failure] says which step
  /// broke, and a retry reuses an upload that already succeeded.
  Future<bool> send() async {
    if (isDemo) {
      throw const AppException('No backend in this build.', code: 'demo');
    }
    if (state.clip == null || state.exerciseName.trim().isEmpty) {
      throw const AppException('Pick a clip and name the exercise.',
          code: 'incomplete');
    }
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      var path = state.uploadedPath;
      if (path == null) {
        path = await upload!(state.clip!);
        emit(state.copyWith(uploadedPath: path, busy: true));
      }
      final sent = await save!(
        storagePath: path,
        exerciseName: state.exerciseName.trim(),
        durationSeconds: state.durationSeconds,
        note: state.note.trim().isEmpty ? null : state.note.trim(),
      );
      emit(state.copyWith(sent: sent, busy: false));
      return sent != null;
    } catch (e) {
      emit(state.copyWith(busy: false, failure: e));
      return false;
    }
  }
}
