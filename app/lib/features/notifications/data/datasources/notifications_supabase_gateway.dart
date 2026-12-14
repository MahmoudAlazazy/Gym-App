import 'package:supabase_flutter/supabase_flutter.dart';

import 'notifications_gateway.dart';

/// The Supabase half: one table, one token table, and realtime over the table.
class NotificationsSupabaseGateway implements NotificationsGateway {
  const NotificationsSupabaseGateway(this._client);

  final SupabaseClient _client;

  static const String _table = 'notifications';
  static const String _tokens = 'device_tokens';

  @override
  Future<List<Map<String, dynamic>>> selectRows() async {
    final rows = await _client
        .from(_table)
        .select('id, kind, title, body, application_id, subscription_id, read_at, created_at')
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

  @override
  Future<void> updateReadAt(String id, DateTime at) async {
    await _client.from(_table).update(readAtPayload(at)).eq('id', id);
  }

  @override
  Future<void> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
  }) async {
    await _client.from(_tokens).upsert({
      'user_id': userId,
      'token': token,
      'platform': platform,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'token');
  }

  @override
  Future<void> deleteDeviceToken(String token) async {
    await _client.from(_tokens).delete().eq('token', token);
  }
}
