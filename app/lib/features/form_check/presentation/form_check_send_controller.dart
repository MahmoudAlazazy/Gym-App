import '../../../core/error/app_exception.dart';
import '../../../core/services/document_picker.dart';
import '../../../core/state/controller.dart';
import '../domain/entities/form_check_clip.dart';
import '../domain/usecases/form_check_usecases.dart';

/// Sending one clip to the coach, in the two steps the database needs.
///
/// The upload and the row are separate so a retry is safe. Once the file is in
/// the bucket its path is kept: if the row insert fails, pressing send again
/// writes the row and uploads nothing, so one clip can never become two rows or
/// two files. Choosing a different clip clears the stored path, because that is
/// a different file.
class FormCheckSendController extends Controller {
  FormCheckSendController({this.upload, this.save});

  final UploadFormCheckClip? upload;
  final SaveFormCheckClip? save;

  PickedDocument? _clip;
  String? _uploadedPath;
  FormCheckClip? _sent;
  String _exerciseName = '';
  String _note = '';
  int? _durationSeconds;

  /// True when the app is running without a backend, which the screen must say
  /// rather than pretend the clip was sent.
  bool get isDemo => upload == null || save == null;

  PickedDocument? get clip => _clip;

  /// The path of a file already in the bucket. Non-null means a retry only has
  /// to write the row.
  String? get uploadedPath => _uploadedPath;

  bool get fileIsStored => _uploadedPath != null;

  FormCheckClip? get sent => _sent;

  String get exerciseName => _exerciseName;
  String get note => _note;
  int? get durationSeconds => _durationSeconds;

  bool get canSend =>
      _clip != null && _exerciseName.trim().isNotEmpty && !busy && !isDemo;

  /// Records the clip the client chose. [durationSeconds] comes from the file
  /// itself when the player could read it, and stays null when it could not.
  void chooseClip(PickedDocument clip, {int? durationSeconds}) {
    _clip = clip;
    _durationSeconds = durationSeconds;
    _uploadedPath = null;
    _sent = null;
    clearFailure();
    notifyListeners();
  }

  void clearClip() {
    _clip = null;
    _durationSeconds = null;
    _uploadedPath = null;
    notifyListeners();
  }

  void setExerciseName(String value) {
    _exerciseName = value;
    notifyListeners();
  }

  void setNote(String value) {
    _note = value;
  }

  /// Uploads if it has not already, then writes the row.
  ///
  /// Returns true when the row exists. On failure [failure] says which step
  /// broke, and a retry reuses an upload that already succeeded.
  Future<bool> send() async {
    if (isDemo) {
      throw const AppException('No backend in this build.', code: 'demo');
    }
    if (_clip == null || _exerciseName.trim().isEmpty) {
      throw const AppException('Pick a clip and name the exercise.',
          code: 'incomplete');
    }
    final uploaded = await run(() async {
      var path = _uploadedPath;
      if (path == null) {
        path = await upload!(_clip!);
        _uploadedPath = path;
      }
      _sent = await save!(
        storagePath: path,
        exerciseName: _exerciseName.trim(),
        durationSeconds: _durationSeconds,
        note: _note.trim().isEmpty ? null : _note.trim(),
      );
    });
    return uploaded && _sent != null;
  }
}
