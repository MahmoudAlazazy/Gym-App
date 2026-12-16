import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/form_check_clip.dart';
import 'form_check_gateway.dart';

/// The real gateway: the clips bucket and the workout_clips table.
class FormCheckSupabaseGateway implements FormCheckGateway {
  const FormCheckSupabaseGateway(this._client);

  final SupabaseClient _client;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Future<String?> coachOf(String clientId) async {
    final List<Map<String, dynamic>> subs = await _client
        .from('subscriptions')
        .select('coach_id')
        .eq('client_id', clientId)
        .inFilter('status', ['active', 'past_due', 'pending']).limit(1);
    if (subs.isNotEmpty) return subs.first['coach_id'] as String?;

    final List<Map<String, dynamic>> assigned = await _client
        .from('workout_assignments')
        .select('coach_id')
        .eq('client_id', clientId)
        .order('created_at', ascending: false)
        .limit(1);
    return assigned.isEmpty ? null : assigned.first['coach_id'] as String?;
  }

  @override
  Future<void> uploadBytes({
    required String path,
    required Uint8List bytes,
    required String extension,
  }) async {
    await _client.storage.from('clips').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: _contentType(extension)),
        );
  }

  @override
  Future<String> insertClip({
    required String clientId,
    required String coachId,
    required String storagePath,
    required String exerciseName,
    int? durationSeconds,
    String? note,
  }) async {
    final row = await _client
        .from('workout_clips')
        .insert({
          'client_id': clientId,
          'coach_id': coachId,
          'storage_path': storagePath,
          'exercise_name': exerciseName,
          if (durationSeconds != null) 'duration_seconds': durationSeconds,
          if (note != null && note.isNotEmpty) 'note': note,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  @override
  Future<List<CoachClip>> clipsForClient(String clientId) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('workout_clips')
        .select('id, client_id, exercise_name, storage_path, duration_seconds, '
            'note, recorded_at, watched_at')
        .eq('client_id', clientId)
        .order('recorded_at', ascending: false);
    return [
      for (final row in rows)
        CoachClip(
          id: row['id'] as String,
          clientId: row['client_id'] as String,
          exerciseName: (row['exercise_name'] as String?) ?? '',
          storagePath: row['storage_path'] as String,
          recordedAt: DateTime.parse(row['recorded_at'] as String).toLocal(),
          durationSeconds: (row['duration_seconds'] as num?)?.toInt(),
          note: row['note'] as String?,
          watchedAt: row['watched_at'] == null
              ? null
              : DateTime.parse(row['watched_at'] as String).toLocal(),
        ),
    ];
  }

  @override
  Future<String> createSignedUrl(String storagePath) =>
      _client.storage.from('clips').createSignedUrl(storagePath, 3600);

  @override
  Future<void> markWatched(String clipId) async {
    await _client
        .from('workout_clips')
        .update({'watched_at': DateTime.now().toUtc().toIso8601String()}).eq(
            'id', clipId);
  }

  static String _contentType(String extension) =>
      switch (extension.toLowerCase()) {
        'mov' => 'video/quicktime',
        'm4v' => 'video/x-m4v',
        _ => 'video/mp4',
      };
}
