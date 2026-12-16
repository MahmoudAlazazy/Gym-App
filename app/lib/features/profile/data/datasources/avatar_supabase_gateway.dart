import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/data/write_result.dart';

/// The storage half of a profile photo: one bucket, one path per person, and
/// the profile column that points at it.
///
/// The bucket and its policies are already in schema.sql: avatars is public to
/// read, and a signed-in user may insert or update only under a first folder
/// equal to his own id, which is exactly the path written here.
class AvatarSupabaseGateway {
  const AvatarSupabaseGateway(this._client);

  final SupabaseClient _client;

  static const bucket = 'avatars';

  Future<String> upload(
      {required Uint8List bytes, required String extension}) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('No signed-in user; a photo needs one.');
    }
    // One fixed name per person: a new photo overwrites the old file, so
    // nothing accumulates in the bucket that the app cannot delete.
    final path = '$userId/avatar.$extension';
    await _client.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: extension == 'png' ? 'image/png' : 'image/jpeg',
            upsert: true,
          ),
        );
    // The version is part of the URL, so the phone asks for the new photo
    // instead of reusing the one it cached for the old one.
    final url = _client.storage.from(bucket).getPublicUrl(path);
    final versioned = '$url?v=${DateTime.now().millisecondsSinceEpoch}';
    final rows = await _client
        .from('profiles')
        .update({'avatar_url': versioned})
        .eq('id', userId)
        .select('id');
    ensureWritten(rows.cast<Map<String, dynamic>>());
    return versioned;
  }
}
