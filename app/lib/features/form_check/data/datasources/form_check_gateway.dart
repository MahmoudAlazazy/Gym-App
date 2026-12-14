import 'dart:typed_data';

import '../../domain/entities/form_check_clip.dart';

/// What the form-check repository needs from the outside world, as an interface
/// so the upload, the row and the failure paths can be tested without a server.
abstract interface class FormCheckGateway {
  /// The signed-in user, or null.
  String? get currentUserId;

  /// The client's coach: the subscription first, then his latest assignment.
  Future<String?> coachOf(String clientId);

  /// Uploads bytes into the private clips bucket at [path].
  Future<void> uploadBytes({
    required String path,
    required Uint8List bytes,
    required String extension,
  });

  /// Inserts the row and returns its id.
  Future<String> insertClip({
    required String clientId,
    required String coachId,
    required String storagePath,
    required String exerciseName,
    int? durationSeconds,
    String? note,
  });

  Future<List<CoachClip>> clipsForClient(String clientId);

  Future<String> createSignedUrl(String storagePath);

  Future<void> markWatched(String clipId);
}
