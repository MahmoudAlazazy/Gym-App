import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/chat_message.dart';

/// The client's thread with his coach, from `chat_messages`.
///
/// The coach on the thread is the one on his subscription (or, before one
/// exists, the coach who assigned his program), which is the same rule the
/// memberships read uses, so the two screens cannot disagree about who his coach
/// is.
class ChatRemoteDataSource {
  const ChatRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<List<ChatMessage>> conversation() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No signed-in user; chat needs one.');
    final coachId = await _coachId(userId);
    if (coachId == null) return const [];

    final List<Map<String, dynamic>> rows = await _client
        .from('chat_messages')
        .select('id, body, sender_id, created_at')
        .eq('client_id', userId)
        .eq('coach_id', coachId)
        .order('created_at')
        .limit(200);

    return [
      for (final row in rows)
        ChatMessage(
          id: row['id'] as String,
          body: (row['body'] as String?) ?? '',
          sentAt: DateTime.parse(row['created_at'] as String).toLocal(),
          fromMe: row['sender_id'] == userId,
        ),
    ];
  }

  /// Supabase realtime over the same thread.
  ///
  /// supabase 2.13.4's stream builder takes a primary key and an order but no
  /// column filters, so the thread is narrowed in Dart. RLS already limits the
  /// rows this client can receive to his own conversation, so the filter is a
  /// belt on top of that, not the only guard.
  Stream<List<ChatMessage>> watch() async* {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No signed-in user; chat needs one.');
    final coachId = await _coachId(userId);
    if (coachId == null) {
      yield const [];
      return;
    }

    // First the read, so the screen is never empty while the socket connects.
    yield await conversation();

    yield* _client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: true)
        .map((List<Map<String, dynamic>> rows) => [
              for (final row in rows)
                if (row['client_id'] == userId && row['coach_id'] == coachId)
                  ChatMessage(
                    id: row['id'] as String,
                    body: (row['body'] as String?) ?? '',
                    sentAt: DateTime.parse(row['created_at'] as String).toLocal(),
                    fromMe: row['sender_id'] == userId,
                  ),
            ]);
  }

  Future<void> send(String body) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No signed-in user; chat needs one.');
    final coachId = await _coachId(userId);
    if (coachId == null) {
      throw StateError('No coach yet: a client can only message his own coach.');
    }
    await _client.from('chat_messages').insert({
      'client_id': userId,
      'coach_id': coachId,
      'sender_id': userId,
      'body': body,
    });
  }

  Future<String?> _coachId(String userId) async {
    final List<Map<String, dynamic>> subs = await _client
        .from('subscriptions')
        .select('coach_id')
        .eq('client_id', userId)
        .inFilter('status', ['active', 'past_due', 'pending'])
        .limit(1);
    if (subs.isNotEmpty) return subs.first['coach_id'] as String?;

    final List<Map<String, dynamic>> assigned = await _client
        .from('workout_assignments')
        .select('coach_id')
        .eq('client_id', userId)
        .order('created_at', ascending: false)
        .limit(1);
    return assigned.isEmpty ? null : assigned.first['coach_id'] as String?;
  }
}
