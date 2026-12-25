import 'dart:async';

import 'package:fpdart/fpdart.dart';

import '../../../core/network/api_client.dart';
import '../domain/chat_failure.dart';
import '../domain/chat_message.dart';
import 'chat_repository.dart';
import '../../../core/utils/json_value.dart';
import '../../../core/data/read_cache.dart';

/// The coach's inbox and threads, through the FIT CLUB API.
///
/// The API has no socket, so [watchThread] polls the same read: one authority,
/// at the cost of up to [pollInterval] of freshness. Reading is a GET and only
/// reads; marking the client's messages read is a write, so it has its own
/// POST ([markRead]) that a retry never repeats by accident.
class ApiChatRepository implements ChatRepository {
  ApiChatRepository(this._api,
      {this.pollInterval = const Duration(seconds: 4), ReadCache? cache})
      : _cache = cache ?? ReadCache(ttl: const Duration(seconds: 10));

  final ApiClient _api;
  final Duration pollInterval;

  /// The inbox as it was a few seconds ago. Short-lived: a conversation list is
  /// worth one screen switch, not a minute of staleness. Every send, delete and
  /// read invalidates it.
  final ReadCache _cache;

  DateTime? _at(Object? value) => JsonValue.date(value);

  @override
  Future<Either<ChatFailure, List<Conversation>>> loadConversations() => guardChat(() async {
    final data = await _cache.read(
        'conversations', () => _api.get('/api/v1/coach/conversations'));
    final items = data is Map<String, dynamic> ? (data['items'] as List<dynamic>?) ?? const <dynamic>[] : const <dynamic>[];
    return [
      for (final row in items.whereType<Map<String, dynamic>>())
        Conversation(
          clientId: row['client_id'] as String? ?? '',
          name: row['client_name'] as String? ?? '',
          avatarUrl: row['avatar_url'] as String?,
          lastBody: row['last_message'] as String?,
          lastAt: _at(row['last_at']),
          unread: (row['unread'] as num?)?.toInt() ?? 0,
        ),
    ];
  });

  @override
  Future<Either<ChatFailure, List<ChatMessage>>> loadThread(String clientId,
          {DateTime? before, int limit = 100}) =>
      guardChat(() async {
    final data = await _api.get('/api/v1/coach/chat/$clientId', query: {
      'limit': limit,
      if (before != null) 'before': before.toUtc().toIso8601String(),
    });
    final items = data is Map<String, dynamic> ? (data['items'] as List<dynamic>?) ?? const <dynamic>[] : const <dynamic>[];
    return [
      for (final row in items.whereType<Map<String, dynamic>>())
        ChatMessage(
          id: row['id'] as String? ?? '',
          body: row['body'] as String? ?? '',
          sentAt: _at(row['created_at']) ?? DateTime.now(),
          // The thread belongs to this client; anything he did not send is mine.
          fromMe: row['sender_id'] != clientId,
          readAt: _at(row['read_at']),
          attachmentUrl: row['attachment_url'] as String?,
          attachmentType: row['attachment_type'] as String?,
          durationSeconds: (row['attachment_duration_s'] as num?)?.toInt(),
          deletedAt: _at(row['deleted_at']),
        ),
    ];
  });

  @override
  Stream<List<ChatMessage>> watchThread(String clientId) async* {
    final first = await loadThread(clientId);
    final opened = first.getOrElse((_) => const <ChatMessage>[]);
    yield opened;
    var last = opened;
    var wait = pollInterval;
    // A quiet thread is polled less and less, up to this cap: the cost of an
    // open thread follows the conversation instead of the clock.
    final idleCap = pollInterval * 5;
    while (true) {
      await Future<void>.delayed(wait);
      final result = await loadThread(clientId);
      final next = result.getOrElse((_) => last);
      final changed = next.length != last.length ||
          (next.isNotEmpty && last.isNotEmpty && next.last.id != last.last.id);
      if (changed) {
        last = next;
        wait = pollInterval;
        yield next;
      } else {
        // Nothing new: back off, and say nothing. A failed poll lands here too,
        // so the last good thread stays on screen and the next tick retries.
        wait = wait * 2 > idleCap ? idleCap : wait * 2;
      }
    }
  }

  @override
  Future<Either<ChatFailure, Unit>> send({
    required String clientId,
    required String body,
    String? attachmentUrl,
    String? attachmentType,
    int? attachmentDurationSeconds,
  }) =>
      guardChat(() async {
        _cache.invalidatePrefix('thread:$clientId');
        _cache.invalidate('conversations');
        await _api.post('/api/v1/coach/chat/$clientId', body: {
          'body': body,
          if (attachmentUrl != null) 'attachment_url': attachmentUrl,
          if (attachmentType != null) 'attachment_type': attachmentType,
          if (attachmentDurationSeconds != null)
            'attachment_duration_s': attachmentDurationSeconds,
        });
        return unit;
      });

  @override
  Future<Either<ChatFailure, String>> uploadVoice(
          {required List<int> bytes, required String extension}) =>
      guardChat(() async {
    final mime = switch (extension.toLowerCase()) {
      'mp3' => 'audio/mpeg',
      _ => 'audio/mp4',
    };
    final data = await _api.uploadFile(
      '/api/v1/uploads',
      bytes: bytes,
      filename: 'note.$extension',
      contentType: mime,
    );
    final url = data is Map<String, dynamic> ? data['url'] as String? : null;
    if (url == null) throw StateError('the upload returned no URL');
    return url;
  });

  @override
  Future<Either<ChatFailure, String>> uploadChatPhoto(
          {required List<int> bytes, required String extension}) =>
      guardChat(() async {
    final mime = switch (extension.toLowerCase()) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      _ => 'image/jpeg',
    };
    final data = await _api.uploadFile(
      '/api/v1/uploads',
      bytes: bytes,
      filename: 'chat.$extension',
      contentType: mime,
    );
    final url = data is Map<String, dynamic> ? data['url'] as String? : null;
    if (url == null) throw StateError('the upload returned no URL');
    return url;
  });

  @override
  Future<Either<ChatFailure, Unit>> deleteMessage(String clientId, String messageId,
          {required bool forEveryone}) =>
      guardChat(() async {
        _cache.invalidatePrefix('thread:$clientId');
        await _api.delete(
          '/api/v1/coach/chat/$clientId/$messageId?scope=${forEveryone ? 'everyone' : 'me'}',
        );
        return unit;
      });

  @override
  Future<Either<ChatFailure, Unit>> markRead(String clientId) => guardChat(() async {
        _cache.invalidate('conversations');
        await _api.post('/api/v1/coach/chat/$clientId/read');
        return unit;
      });
}
