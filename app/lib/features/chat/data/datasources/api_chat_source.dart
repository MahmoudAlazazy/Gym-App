import 'dart:async';

import 'package:fpdart/fpdart.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/chat_attachment.dart';
import '../../domain/entities/chat_message.dart';
import 'chat_source.dart';
import '../../../../core/error/app_failure.dart';

/// The client's thread with his coach, through the FIT CLUB API.
///
/// The API has no socket, so [watch] polls the same read on a short interval:
/// one authority, at the cost of up to [pollInterval] of freshness. Typing is the
/// one thing the API does not serve yet, and both typing methods say so instead
/// of pretending: the indicator stays off until the endpoint exists.
class ApiChatSource implements ChatSource {
  ApiChatSource(this._api, {this.pollInterval = const Duration(seconds: 4)});

  final ApiClient _api;
  final Duration pollInterval;

  String? _myId;

  Future<String> _me() async {
    final cached = _myId;
    if (cached != null) return cached;
    final data = await _api.get('/api/v1/auth/me');
    String? id;
    if (data is Map<String, dynamic>) {
      final user = data['user'];
      if (user is Map<String, dynamic>) id = user['id'] as String?;
    }
    if (id == null) throw StateError('The session has no user id.');
    _myId = id;
    return id;
  }

  @override
  Future<Either<AppFailure, List<ChatMessage>>> conversation() =>
      guardFailure(() async {
        final me = await _me();
        final data =
            await _api.get('/api/v1/client/chat', query: {'limit': 100});
        final items = data is Map<String, dynamic>
            ? (data['items'] as List<dynamic>?) ?? const []
            : const <dynamic>[];
        return [
          for (final row in items.whereType<Map<String, dynamic>>())
            _map(row, me),
        ];
      });

  @override
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
          {int limit = 50}) =>
      guardFailure(() async {
        final me = await _me();
        final data = await _api.get('/api/v1/client/chat', query: {
          'before': before.toUtc().toIso8601String(),
          'limit': limit,
        });
        final items = data is Map<String, dynamic>
            ? (data['items'] as List<dynamic>?) ?? const []
            : const <dynamic>[];
        return [
          for (final row in items.whereType<Map<String, dynamic>>())
            _map(row, me),
        ];
      });

  @override
  Stream<List<ChatMessage>> watch() async* {
    // First read straight away so the screen is never empty, then on a timer.
    final opened = await conversation();
    yield opened.getOrElse((_) => const <ChatMessage>[]);
    yield* Stream<List<ChatMessage>>.periodic(pollInterval)
        .asyncMap((_) => conversation())
        .map((result) => result
            .getOrElse((_) => opened.getOrElse((_) => const <ChatMessage>[])))
        .handleError((Object _) {
      // A poll that fails leaves the last good list on screen; the next tick
      // tries again. A dropped read must not tear the thread down.
    });
  }

  @override
  Future<Either<AppFailure, Unit>> send(String body, {String? clientToken}) =>
      guardFailure(() async {
        // The token is what makes a retry the same message instead of a second
        // one: the API answers with the row it already wrote when it repeats.
        await _api.post('/api/v1/client/chat', body: {
          'body': body,
          if (clientToken != null) 'client_token': clientToken,
        });
        return unit;
      });

  @override
  Future<Either<AppFailure, Unit>> sendAttachment(ChatAttachment attachment,
          {String? clientToken, void Function(double progress)? onProgress}) =>
      guardFailure(() async {
        final kind = attachment.type;
        if (kind != 'image' && kind != 'video' && kind != 'audio') {
          throw UnsupportedError(
              'The chat endpoint takes pictures, clips and recorded notes; a "$kind" file has no field yet.');
        }
        // The type travels with the bytes: a multipart part with no type is sent as
        // application/octet-stream, and a server that filters on type refuses it.
        final uploaded = await _api.uploadFile(
          '/api/v1/uploads',
          bytes: attachment.bytes,
          filename: attachment.name,
          contentType: attachment.mime,
          onProgress: (sent, total) {
            if (total > 0) onProgress?.call((sent / total).clamp(0.0, 1.0));
          },
        );
        final url = uploaded is Map<String, dynamic>
            ? uploaded['url'] as String?
            : null;
        if (url == null) throw StateError('The upload returned no URL.');
        await _api.post('/api/v1/client/chat', body: {
          // A note is the recording, not its file name: the row carries no words,
          // so the other side shows a player and not a line of text.
          'body': kind == 'audio' ? '' : attachment.name,
          'attachment_url': url,
          'attachment_type': kind,
          if (attachment.seconds != null)
            'attachment_duration_s': attachment.seconds,
          if (clientToken != null) 'client_token': clientToken,
        });
        return unit;
      });

  @override
  Future<Either<AppFailure, Unit>> deleteMessage(String messageId,
          {required bool forEveryone}) =>
      guardFailure(() async {
        await _api.delete(
          '/api/v1/client/chat/$messageId?scope=${forEveryone ? 'everyone' : 'me'}',
        );
        return unit;
      });

  /// The API has no presence channel yet, so nothing is emitted and the typing
  /// indicator stays off. This is a gap in the API, not a decision to hide it.
  @override
  Stream<bool> peerTyping() => const Stream<bool>.empty();

  @override
  Future<Either<AppFailure, Unit>> setTyping(bool typing) async =>
      const Right(unit);

  ChatMessage _map(Map<String, dynamic> row, String me) {
    DateTime? at(Object? value) =>
        value is String ? DateTime.tryParse(value)?.toLocal() : null;
    final url = row['attachment_url'] as String?;
    return ChatMessage(
      id: row['id'] as String,
      body: (row['body'] as String?) ?? '',
      sentAt: at(row['created_at']) ?? DateTime.now(),
      fromMe: row['sender_id'] == me,
      deliveredAt: at(row['delivered_at']),
      readAt: at(row['read_at']),
      attachmentPath: url,
      attachmentType: row['attachment_type'] as String?,
      attachmentDurationS: (row['attachment_duration_s'] as num?)?.toInt(),
      // Uploads come back as a full URL from the API, so there is nothing to
      // sign: the link is the file.
      mediaUrl: url,
      deletedAt: at(row['deleted_at']),
    );
  }
}
