import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/chat_failure.dart';
import '../domain/chat_message.dart';

/// The coach's threads, one per client, from `chat_messages`.
///
/// The read on open is the fallback; the realtime stream is what makes the
/// thread live. A socket that drops leaves the conversation on screen and the
/// screen says it is not live instead of pretending.
abstract class ChatRepository {
  Future<Either<ChatFailure, List<Conversation>>> loadConversations();

  Future<Either<ChatFailure, List<ChatMessage>>> loadThread(String clientId);

  Stream<List<ChatMessage>> watchThread(String clientId);

  Future<Either<ChatFailure, Unit>> send({
    required String clientId,
    required String body,
    String? attachmentUrl,
    String? attachmentType,
    int? attachmentDurationSeconds,
  });

  /// Stores one picture and returns the URL the API serves it from. The thread
  /// sends that URL with the message, so the file and the words arrive as one
  /// row instead of two steps that can disagree.
  Future<Either<ChatFailure, String>> uploadChatPhoto({required List<int> bytes, required String extension});

  /// The same for a recorded note: the phone records AAC in an MP4 container,
  /// which the API stores as audio/mp4.
  Future<Either<ChatFailure, String>> uploadVoice({required List<int> bytes, required String extension});

  /// Takes a message back from both sides, or hides it from this one.
  Future<Either<ChatFailure, Unit>> deleteMessage(String clientId, String messageId, {required bool forEveryone});

  /// Marks the client's messages in this thread as read by the coach.
  Future<Either<ChatFailure, Unit>> markRead(String clientId);
}

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._db);

  final SupabaseClient _db;

  String get _coachId {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  @override
  Future<Either<ChatFailure, List<Conversation>>> loadConversations() => guardChat(() async {
    final coachId = _coachId;
    final subs = await _db
        .from('subscriptions')
        .select('client_id')
        .eq('coach_id', coachId)
        .eq('status', 'active');
    if (subs.isEmpty) return const [];
    final clientIds = <String>{
      for (final row in subs)
        if (row['client_id'] != null) row['client_id'] as String,
    };

    final results = await Future.wait<Object?>([
      _db
          .from('profiles')
          .select('id, full_name, avatar_url')
          .inFilter('id', clientIds.toList()),
      _db
          .from('chat_messages')
          .select('client_id, sender_id, body, created_at, read_at')
          .eq('coach_id', coachId)
          .order('created_at', ascending: false)
          .limit(600),
    ]);
    final profiles = {
      for (final row in results[0] as List<Map<String, dynamic>>)
        row['id'] as String: row,
    };
    final messages = results[1] as List<Map<String, dynamic>>;

    final conversations = <Conversation>[];
    for (final id in clientIds) {
      final mine = messages.where((m) => m['client_id'] == id).toList();
      final unread = mine
          .where((m) => m['sender_id'] == id && m['read_at'] == null)
          .length;
      final last = mine.isEmpty ? null : mine.first;
      conversations.add(Conversation(
        clientId: id,
        name: (profiles[id]?['full_name'] as String?) ?? '',
        avatarUrl: profiles[id]?['avatar_url'] as String?,
        lastBody: last?['body'] as String?,
        lastAt: last == null ? null : DateTime.parse(last['created_at'] as String).toLocal(),
        unread: unread,
        mineLast: last != null && last['sender_id'] == coachId,
      ));
    }
    conversations.sort((a, b) {
      final left = a.lastAt;
      final right = b.lastAt;
      if (left == null && right == null) return a.name.compareTo(b.name);
      if (left == null) return 1;
      if (right == null) return -1;
      return right.compareTo(left);
    });
    return conversations;
  });

  @override
  Future<Either<ChatFailure, List<ChatMessage>>> loadThread(String clientId) =>
      guardChat(() async {
    final coachId = _coachId;
    final rows = await _db
        .from('chat_messages')
        .select('id, body, sender_id, created_at, read_at')
        .eq('coach_id', coachId)
        .eq('client_id', clientId)
        .order('created_at')
        .limit(300);
    return [for (final row in rows) _map(row, coachId)];
  });

  @override
  Stream<List<ChatMessage>> watchThread(String clientId) async* {
    final coachId = _coachId;
    // The read first, so the thread is never empty while the socket connects.
    final opened = await loadThread(clientId);
    yield opened.getOrElse((_) => const <ChatMessage>[]);
    yield* _db
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .map((rows) => [
              for (final row in rows)
                if (row['client_id'] == clientId && row['coach_id'] == coachId)
                  _map(row, coachId),
            ]);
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
    final coachId = _coachId;
    await _db.from('chat_messages').insert({
      'client_id': clientId,
      'coach_id': coachId,
      'sender_id': coachId,
      'body': body,
      if (attachmentUrl != null) 'attachment_url': attachmentUrl,
      if (attachmentType != null) 'attachment_type': attachmentType,
      if (attachmentDurationSeconds != null)
        'attachment_duration_s': attachmentDurationSeconds,
    });
    return unit;
  });

  @override
  Future<Either<ChatFailure, String>> uploadChatPhoto(
          {required List<int> bytes, required String extension}) =>
      guardChat(() async {
        throw StateError('Photos need the API; this build has no server.');
      });

  @override
  Future<Either<ChatFailure, String>> uploadVoice(
          {required List<int> bytes, required String extension}) =>
      guardChat(() async {
        throw StateError('Voice notes need the API; this build has no server.');
      });

  @override
  Future<Either<ChatFailure, Unit>> deleteMessage(String clientId, String messageId,
          {required bool forEveryone}) =>
      guardChat(() async {
        throw StateError('Deleting a message needs the API; this build has no server.');
      });

  @override
  Future<Either<ChatFailure, Unit>> markRead(String clientId) => guardChat(() async {
    final coachId = _coachId;
    await _db
        .from('chat_messages')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('coach_id', coachId)
        .eq('client_id', clientId)
        .eq('sender_id', clientId)
        .isFilter('read_at', null);
    return unit;
  });

  ChatMessage _map(Map<String, dynamic> row, String coachId) => ChatMessage(
        id: row['id'] as String,
        body: (row['body'] as String?) ?? '',
        sentAt: DateTime.parse(row['created_at'] as String).toLocal(),
        fromMe: row['sender_id'] == coachId,
        readAt: row['read_at'] == null
            ? null
            : DateTime.parse(row['read_at'] as String).toLocal(),
      );
}
