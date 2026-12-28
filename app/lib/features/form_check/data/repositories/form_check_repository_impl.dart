import 'dart:typed_data';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/repository_guard.dart';
import '../../../../core/services/document_picker.dart';
import '../../domain/entities/form_check_clip.dart';
import '../../domain/repositories/form_check_repository.dart';
import '../datasources/form_check_gateway.dart';

/// The form-check repository: one upload, one row, and errors that say which of
/// the two failed.
///
/// The codes matter to the screens: [FormCheckRepository.missingBucket] means file 19 was never run
/// on this project, and the screen names that file instead of showing a storage
/// error nobody can act on.
class FormCheckRepositoryImpl implements FormCheckRepository {
  const FormCheckRepositoryImpl(this._gateway);

  final FormCheckGateway _gateway;

  static const String notSignedIn = 'not_signed_in';

  @override
  Future<bool> hasCoach() async {
    final userId = _gateway.currentUserId;
    if (userId == null) return false;
    return guardRepository(() async => await _gateway.coachOf(userId) != null);
  }

  @override
  Future<String> uploadClip(PickedDocument clip) async {
    final userId = _gateway.currentUserId;
    if (userId == null) {
      throw const AppException('No signed-in user.', code: notSignedIn);
    }
    final path =
        '$userId/${DateTime.now().millisecondsSinceEpoch}.${clip.extension}';
    return guardRepository(() async {
      await _gateway.uploadBytes(
          path: path, bytes: clip.bytes, extension: clip.extension);
      return path;
    });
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
      throw const AppException('This client has no coach yet.',
          code: FormCheckRepository.noCoach);
    }
    return guardRepository(() async {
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
    });
  }

  @override
  Future<List<CoachClip>> clipsForClient(String clientId) async {
    return guardRepository(() async {
      return await _gateway.clipsForClient(clientId);
    });
  }

  @override
  Future<String> signedUrl(String storagePath) async {
    return guardRepository(() async {
      return await _gateway.createSignedUrl(storagePath);
    });
  }

  @override
  Future<void> markWatched(String clipId) async {
    return guardRepository(() async {
      await _gateway.markWatched(clipId);
    });
  }
}

/// Kept so a caller that already holds bytes does not need to build a
/// PickedDocument to retry an upload.
Uint8List bytesOf(PickedDocument clip) => clip.bytes;
