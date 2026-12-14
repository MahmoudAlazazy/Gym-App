import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/services/document_picker.dart';
import '../../domain/entities/form_check_clip.dart';

/// Uploads a form-check clip to the `clips` bucket and records the row in
/// `workout_clips`, which is the table the coach's side reads.
///
/// The clip is whatever the phone recorded: the app does not film it. In-app
/// recording needs a camera plugin and is not built.
class FormCheckRemoteDataSource {
  const FormCheckRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<FormCheckClip> send({
    required String exerciseName,
    required PickedDocument clip,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AppException('Sign in before sending a clip.', code: 'auth');
    }
    final coachId = await _coachOf(userId);
    if (coachId == null) {
      throw const AppException(
        'No coach yet, so there is nobody to send the clip to.',
        code: 'no-coach',
      );
    }

    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.${clip.extension}';
    await _client.storage.from('clips').uploadBinary(
          path,
          clip.bytes,
          fileOptions: FileOptions(contentType: _contentType(clip.extension)),
        );

    await _client.from('workout_clips').insert({
      'client_id': userId,
      'coach_id': coachId,
      'storage_path': path,
      'exercise_name': exerciseName,
    });

    return FormCheckClip(
      exerciseName: exerciseName,
      storagePath: path,
      sentAt: DateTime.now(),
    );
  }

  /// His coach: the active subscription, else the coach of his latest
  /// assignment, which is the same rule memberships use.
  Future<String?> _coachOf(String userId) async {
    final List<Map<String, dynamic>> subs = await _client
        .from('subscriptions')
        .select('coach_id')
        .eq('client_id', userId)
        .eq('status', 'active')
        .limit(1);
    if (subs.isNotEmpty) return subs.first['coach_id'] as String?;
    final List<Map<String, dynamic>> assigned = await _client
        .from('workout_assignments')
        .select('coach_id')
        .eq('client_id', userId)
        .order('created_at', ascending: false)
        .limit(1);
    if (assigned.isNotEmpty) return assigned.first['coach_id'] as String?;
    return null;
  }

  String _contentType(String extension) => switch (extension) {
        'mov' => 'video/quicktime',
        'm4v' => 'video/x-m4v',
        _ => 'video/mp4',
      };
}
