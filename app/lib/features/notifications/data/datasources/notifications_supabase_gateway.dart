import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/data/write_result.dart';
import 'notifications_gateway.dart';

/// The Supabase half: one table, one token table, and realtime over the table.
class NotificationsSupabaseGateway implements NotificationsGateway {
  const NotificationsSupabaseGateway(this._client);

  final SupabaseClient _client;

  static const String _table = 'notifications';
  // The table is push_tokens in the database, keyed on profile_id. The app
  // used to write device_tokens with user_id, which is no table and no column:
  // every token registration failed and no notification could reach a closed app.
  static const String _tokens = 'push_tokens';

  @override
  Future<List<Map<String, dynamic>>> selectRows() async {
    final rows = await _client
        .from(_table)
        .select(
            'id, kind, title, body, application_id, subscription_id, read_at, created_at')
        .order('created_at', ascending: false)
        .limit(50);
    return rows.cast<Map<String, dynamic>>();
  }

  @override
  Stream<List<Map<String, dynamic>>> watchRows() => _client
      .from(_table)
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.cast<Map<String, dynamic>>());

  /// The Supabase build counts from the rows it reads; there is no count
  /// endpoint on that path, and a null says so rather than inventing one.
  @override
  Future<int?> unreadCount() async => null;

  @override
  Future<void> updateReadAt(String id, DateTime at) async {
    final rows = await _client
        .from(_table)
        .update(readAtPayload(at))
        .eq('id', id)
        .select('id');
    ensureWritten(rows.cast<Map<String, dynamic>>());
  }

  @override
  Future<void> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
  }) async {
    await _client.from(_tokens).upsert({
      'profile_id': userId,
      'token': token,
      'platform': platform,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      // The unique key is (profile_id, token), not token alone.
    }, onConflict: 'profile_id,token');
  }

  @override
  Future<void> deleteDeviceToken(String token) async {
    await _client.from(_tokens).delete().eq('token', token);
  }
}
