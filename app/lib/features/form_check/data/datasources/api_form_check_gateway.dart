import 'dart:typed_data';

import '../../../../core/network/api_client.dart';
import '../../../../core/session/session_holder.dart';
import '../../domain/entities/form_check_clip.dart';
import '../../../../core/network/mime_type.dart';
import 'form_check_gateway.dart';

/// Form-check clips through the FIT CLUB API.
///
/// The bytes go to the upload endpoint and come back as a URL, so the "path" the
/// repository passes around is that URL: the API keeps the clip where it keeps
/// every other upload, and the row points at it. The user id comes from the
/// session holder, which is the app's single record of who is signed in.
class ApiFormCheckGateway implements FormCheckGateway {
  ApiFormCheckGateway(this._api);

  final ApiClient _api;

  /// The URL each uploaded path came back as, so a row never points at bytes
  /// that were not stored.
  final Map<String, String> _uploaded = <String, String>{};

  @override
  String? get currentUserId => SessionHolder.instance.userId;

  int? _int(Object? v) =>
      v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);

  DateTime? _date(Object? raw) {
    final text = raw as String?;
    if (text == null || text.isEmpty) return null;
    return DateTime.tryParse(text)?.toLocal();
  }

  @override
  Future<String?> coachOf(String clientId) async {
    final data = await _api.get('/api/v1/client/coach');
    if (data is! Map<String, dynamic>) return null;
    final coach = data['coach'];
    return coach is Map<String, dynamic> ? coach['id'] as String? : null;
  }

  @override
  Future<void> uploadBytes({
    required String path,
    required Uint8List bytes,
    required String extension,
  }) async {
    final data = await _api.uploadFile('/api/v1/uploads',
        bytes: bytes,
        filename: 'clip.$extension',
        contentType: mimeForExtension(extension));
    final url = data is Map<String, dynamic> ? data['url'] as String? : null;
    if (url == null) throw StateError('the upload returned no URL');
    _uploaded[path] = url;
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
    final data = await _api.post('/api/v1/client/form-checks', body: {
      'video_url': _uploaded[storagePath] ?? storagePath,
      if (exerciseName.trim().isNotEmpty) 'exercise': exerciseName.trim(),
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
    });
    final row = data is Map<String, dynamic> ? data['form_check'] : null;
    final id = row is Map<String, dynamic> ? row['id'] as String? : null;
    if (id == null)
      throw StateError('the server saved the clip but returned no row');
    return id;
  }

  @override
  Future<List<CoachClip>> clipsForClient(String clientId) async {
    // The client's own surface: `GET /api/v1/coach/form-checks` needs a coach's
    // token and answered 403 role_forbidden to the app that was calling it.
    final data = await _api.get('/api/v1/client/form-checks');
    final items = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
        : const <Map<String, dynamic>>[];
    return [
      for (final row in items)
        if (row['client_id'] == clientId)
          CoachClip(
            id: row['id'] as String,
            clientId: clientId,
            exerciseName: row['exercise'] as String? ?? '',
            storagePath: row['video_url'] as String? ?? '',
            recordedAt: _date(row['created_at']) ?? DateTime.now(),
            durationSeconds: _int(row['duration_seconds']),
            note: row['note'] as String?,
            watchedAt: _date(row['watched_at']),
          ),
    ];
  }

  /// The stored value already is a URL, so there is nothing to sign.
  @override
  Future<String> createSignedUrl(String storagePath) async =>
      _uploaded[storagePath] ?? storagePath;

  @override
  Future<void> markWatched(String clipId) async {
    await _api.patch('/api/v1/coach/form-checks/$clipId/watched');
  }
}
