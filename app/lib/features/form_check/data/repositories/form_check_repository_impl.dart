import 'dart:typed_data';


import '../../../../core/error/app_exception.dart';
import '../../../../core/services/document_picker.dart';
import '../../domain/entities/form_check_clip.dart';
import '../../domain/repositories/form_check_repository.dart';
import '../datasources/form_check_gateway.dart';

/// The form-check repository: one upload, one row, and errors that say which of
/// the two failed.
///
/// The codes matter to the screens: [missingBucket] means file 19 was never run
/// on this project, and the screen names that file instead of showing a storage
/// error nobody can act on.
class FormCheckRepositoryImpl implements FormCheckRepository {
  const FormCheckRepositoryImpl(this._gateway);

  final FormCheckGateway _gateway;

  static const String missingBucket = 'clips_bucket_missing';
  static const String noCoach = 'no_coach';
  static const String notSignedIn = 'not_signed_in';

  @override
  Future<String> uploadClip(PickedDocument clip) async {
    final userId = _gateway.currentUserId;
    if (userId == null) {
      throw const AppException('No signed-in user.', code: notSignedIn);
    }
    final path =
        '$userId/${DateTime.now().millisecondsSinceEpoch}.${clip.extension}';
    try {
      await _gateway.uploadBytes(
          path: path, bytes: clip.bytes, extension: clip.extension);
      return path;
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<FormCheckClip> saveClip({
    required String storagePath,
    required String exerciseName,
    int? durationSeconds,
    String? note,
  }) async {
    final userId = _gateway.currentUserId;
    if (userId == null) {
      throw const AppException('No signed-in user.', code: notSignedIn);
    }
    final coachId = await _gateway.coachOf(userId);
    if (coachId == null) {
      throw const AppException('This client has no coach yet.', code: noCoach);
    }
    try {
      final id = await _gateway.insertClip(
        clientId: userId,
        coachId: coachId,
        storagePath: storagePath,
        exerciseName: exerciseName,
        durationSeconds: durationSeconds,
        note: note,
      );
      return FormCheckClip(
        id: id,
        exerciseName: exerciseName,
        storagePath: storagePath,
        sentAt: DateTime.now(),
        durationSeconds: durationSeconds,
        note: note,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<List<CoachClip>> clipsForClient(String clientId) async {
    try {
      return await _gateway.clipsForClient(clientId);
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<String> signedUrl(String storagePath) async {
    try {
      return await _gateway.createSignedUrl(storagePath);
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<void> markWatched(String clipId) async {
    try {
      await _gateway.markWatched(clipId);
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}

/// Kept so a caller that already holds bytes does not need to build a
/// PickedDocument to retry an upload.
Uint8List bytesOf(PickedDocument clip) => clip.bytes;
