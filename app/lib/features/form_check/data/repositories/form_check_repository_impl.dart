import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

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
    } on StorageException catch (e) {
      throw AppException(e.message, code: _code(e));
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
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<List<CoachClip>> clipsForClient(String clientId) async {
    try {
      return await _gateway.clipsForClient(clientId);
    } on PostgrestException catch (e) {
      if (e.code == '42703' || e.message.contains('watched_at')) {
        // File 22 adds watched_at; without it the list still loads, minus the
        // watched state, rather than failing outright.
        throw AppException(e.message, code: 'missing_watched_column');
      }
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<String> signedUrl(String storagePath) async {
    try {
      return await _gateway.createSignedUrl(storagePath);
    } on StorageException catch (e) {
      throw AppException(e.message, code: _code(e));
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  @override
  Future<void> markWatched(String clipId) async {
    try {
      await _gateway.markWatched(clipId);
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }

  /// A missing bucket is the one storage failure with an action behind it: run
  /// supabase/19-form-check-clips.sql.
  static String _code(StorageException e) {
    final message = e.message.toLowerCase();
    if (message.contains('bucket not found') ||
        message.contains('bucket') && message.contains('not found') ||
        e.statusCode == '404') {
      return missingBucket;
    }
    return e.statusCode ?? 'storage';
  }
}

/// Kept so a caller that already holds bytes does not need to build a
/// PickedDocument to retry an upload.
Uint8List bytesOf(PickedDocument clip) => clip.bytes;
