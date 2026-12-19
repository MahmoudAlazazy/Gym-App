import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:fpdart/fpdart.dart';

import '../../domain/chat_failure.dart';
import '../../domain/entities/chat_attachment.dart';
import '../../domain/entities/chat_message.dart';
import 'chat_source.dart';

/// The client's thread with his coach, from `chat_messages`.
///
/// The coach on the thread is the one on his subscription (or, before one
/// exists, the coach who assigned his program), which is the same rule the
/// memberships read uses, so the two screens cannot disagree about who his coach
/// is.
class ChatRemoteDataSource implements ChatSource {
  ChatRemoteDataSource(this._client);

  final SupabaseClient _client;

  /// The private bucket from 27-chat-receipts-media.sql. Its policies allow the
  /// two people in the conversation, and write only under the sender's folder.
  static const mediaBucket = 'chat-media';

  static const _columns =
      'id, body, sender_id, created_at, delivered_at, read_at, '
      'client_token, attachment_path, attachment_type, attachment_name, attachment_bytes';

  @override
  Future<Either<ChatFailure, List<ChatMessage>>> conversation() => guardChat(() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No signed-in user; chat needs one.');
    final coachId = await _coachId(userId);
    if (coachId == null) return const [];

    final List<Map<String, dynamic>> rows = await _client
        .from('chat_messages')
        .select(_columns)
        .eq('client_id', userId)
        .eq('coach_id', coachId)
        .order('created_at')
        .limit(200);

    final messages = [for (final row in rows) _map(row, userId)];
    // The bucket is private, so a bubble's picture needs a short-lived link.
    // A path that cannot be signed stays a path: the bubble says the file is
    // there and cannot be shown, which is true, instead of showing nothing.
    for (var i = 0; i < messages.length; i++) {
      final path = messages[i].attachmentPath;
      if (path == null) continue;
      try {
        final url =
            await _client.storage.from(mediaBucket).createSignedUrl(path, 3600);
        messages[i] = messages[i].copyWith(mediaUrl: url);
      } catch (_) {
        // Left unsigned on purpose; the bubble draws the file, not a broken image.
      }
    }
    return messages;
  });

  ChatMessage _map(Map<String, dynamic> row, String userId) {
    DateTime? at(Object? value) =>
        value == null ? null : DateTime.parse(value as String).toLocal();
    return ChatMessage(
      id: row['id'] as String,
      body: (row['body'] as String?) ?? '',
      sentAt: DateTime.parse(row['created_at'] as String).toLocal(),
      fromMe: row['sender_id'] == userId,
      // The two timestamps the sender's ticks read from.
      deliveredAt: at(row['delivered_at']),
      readAt: at(row['read_at']),
      clientToken: row['client_token'] as String?,
      attachmentPath: row['attachment_path'] as String?,
      attachmentType: row['attachment_type'] as String?,
      attachmentName: row['attachment_name'] as String?,
      attachmentBytes: row['attachment_bytes'] as int?,
    );
  }

  /// Supabase realtime over the same thread.
  ///
  /// supabase 2.13.4's stream builder takes a primary key and an order but no
  /// column filters, so the thread is narrowed in Dart. RLS already limits the
  /// rows this client can receive to his own conversation, so the filter is a
  /// belt on top of that, not the only guard.
  @override
  Stream<List<ChatMessage>> watch() async* {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No signed-in user; chat needs one.');
    final coachId = await _coachId(userId);
    if (coachId == null) {
      yield const [];
      return;
    }

    // First the read, so the screen is never empty while the socket connects.
    yield (await conversation())
        .getOrElse((_) => const <ChatMessage>[]);

    yield* _client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: true)
        .map((List<Map<String, dynamic>> rows) => [
              for (final row in rows)
                if (row['client_id'] == userId && row['coach_id'] == coachId)
                  _map(row, userId),
            ]);
  }

  @override
  Future<Either<ChatFailure, Unit>> send(String body, {String? clientToken}) =>
      guardChat(() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No signed-in user; chat needs one.');
    final coachId = await _coachId(userId);
    if (coachId == null) {
      throw StateError(
          'No coach yet: a client can only message his own coach.');
    }
    await _client.from('chat_messages').insert({
      'client_id': userId,
      'coach_id': coachId,
      'sender_id': userId,
      'body': body,
      if (clientToken != null) 'client_token': clientToken,
    });
    return unit;
  });

  @override
  Future<Either<ChatFailure, Unit>> sendAttachment(ChatAttachment attachment,
      {String? clientToken,
      void Function(double progress)? onProgress}) =>
      guardChat(() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null)
      throw StateError('No signed-in user; a file needs one.');
    final coachId = await _coachId(userId);
    if (coachId == null) {
      throw StateError(
          'No coach yet: a client can only message his own coach.');
    }

    // Under the sender's own folder: the write policy checks that first segment
    // against auth.uid(), and the name is stripped of anything a path cannot
    // carry so a phone's file name cannot decide where the file lands.
    final safeName =
        attachment.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = '$userId/${_uuid()}_$safeName';
    final bucket = _client.storage.from(mediaBucket);
    await bucket.uploadBinary(
      path,
      attachment.bytes,
      fileOptions: FileOptions(contentType: attachment.mime, upsert: false),
    );

    try {
      await _client.from('chat_messages').insert({
        'client_id': userId,
        'coach_id': coachId,
        'sender_id': userId,
        'attachment_path': path,
        'attachment_type': attachment.type,
        'attachment_name': attachment.name,
        'attachment_bytes': attachment.bytes.length,
        if (clientToken != null) 'client_token': clientToken,
      });
    } catch (_) {
      // A file with no row is a file the other side never sees. Take it back
      // out rather than leave it in the bucket for nobody.
      try {
        await bucket.remove([path]);
      } catch (_) {
        // Nothing more can be done here; the caller still gets the real error.
      }
      rethrow;
    }
    return unit;
  });

  RealtimeChannel? _presence;

  /// Typing is presence on the conversation's channel: it exists only while a
  /// screen is open, and nothing is written to the database for it.
  @override
  Future<Either<ChatFailure, Unit>> deleteMessage(String messageId,
          {required bool forEveryone}) =>
      guardChat(() async {
    // The bucket build talks to the database directly and has no API to run the
    // take-back rule on, so it hides the row from this side only.
    if (forEveryone) {
      throw UnsupportedError('Deleting for both sides needs the API.');
    }
    await _client.from('chat_message_hides').insert({
      'message_id': messageId,
      'user_id': _client.auth.currentUser?.id,
    });
    return unit;
  });

  @override
  Stream<bool> peerTyping() {
    final controller = StreamController<bool>();
    var closed = false;

    void emit() {
      final channel = _presence;
      if (channel == null || closed) return;
      final userId = _client.auth.currentUser?.id;
      final typing = channel.presenceState().any((state) =>
          state.key != userId &&
          state.presences
              .any((presence) => presence.payload['typing'] == true));
      controller.add(typing);
    }

    Future<void> start() async {
      final userId = _client.auth.currentUser?.id;
      final coachId = userId == null ? null : await _coachId(userId);
      if (userId == null || coachId == null) {
        if (!closed) await controller.close();
        return;
      }
      final channel = _client.channel(
        'chat:$coachId:$userId',
        opts: RealtimeChannelConfig(key: userId, enabled: true),
      );
      _presence = channel;
      channel
          .onPresenceSync((_) => emit())
          .onPresenceJoin((_) => emit())
          .onPresenceLeave((_) => emit());
      channel.subscribe();
    }

    controller.onListen = start;
    controller.onCancel = () async {
      closed = true;
      final channel = _presence;
      _presence = null;
      if (channel != null) {
        try {
          await _client.removeChannel(channel);
        } catch (_) {
          // The socket may already be gone; nothing is left to clean.
        }
      }
    };
    return controller.stream;
  }

  @override
  Future<Either<ChatFailure, Unit>> setTyping(bool typing) =>
      guardChat(() async {
    final channel = _presence;
    if (channel == null) return unit;
    try {
      await channel.track({
        'user_id': _client.auth.currentUser?.id,
        'typing': typing,
      });
    } catch (_) {
      // Presence is best-effort: a lost typing signal costs a hint, nothing else.
    }
    return unit;
  });

  Future<String?> _coachId(String userId) async {
    final List<Map<String, dynamic>> subs = await _client
        .from('subscriptions')
        .select('coach_id')
        .eq('client_id', userId)
        .inFilter('status', ['active', 'past_due', 'pending']).limit(1);
    if (subs.isNotEmpty) return subs.first['coach_id'] as String?;

    final List<Map<String, dynamic>> assigned = await _client
        .from('workout_assignments')
        .select('coach_id')
        .eq('client_id', userId)
        .order('created_at', ascending: false)
        .limit(1);
    return assigned.isEmpty ? null : assigned.first['coach_id'] as String?;
  }

  /// A v4 UUID, because `client_token` is a uuid column and the duplicate guard
  /// is what makes a retry safe.
  static String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
