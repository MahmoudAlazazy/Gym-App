import 'dart:async';

import '../../../../core/network/api_client.dart';
import 'notifications_gateway.dart';

/// Notifications through the FIT CLUB API.
///
/// The API has no socket, so the live list is a poll: every [pollInterval] the
/// same read runs again and the stream emits only when the rows actually
/// changed. That is the same choice the chat uses, and it keeps the app free of
/// a second transport.
///
/// The API stores the ids a decision is about inside the row's `data`, so they
/// are flattened here into the row shape the app already maps.
class ApiNotificationsGateway implements NotificationsGateway {
  ApiNotificationsGateway(this._api,
      {this.pollInterval = const Duration(seconds: 30)});

  final ApiClient _api;
  final Duration pollInterval;

  Map<String, dynamic> _row(Map<String, dynamic> raw) {
    final data = raw['data'];
    final extra =
        data is Map<String, dynamic> ? data : const <String, dynamic>{};
    return {
      ...raw,
      'application_id': extra['application_id'],
      'subscription_id': extra['subscription_id'],
    };
  }

  List<Map<String, dynamic>> _items(Object? data) =>
      data is Map<String, dynamic>
          ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(_row)
              .toList()
          : const <Map<String, dynamic>>[];

  @override
  Future<List<Map<String, dynamic>>> selectRows() async {
    final data = await _api.get('/api/v1/notifications', query: {'limit': 30});
    return _items(data);
  }

  @override
  Stream<List<Map<String, dynamic>>> watchRows() async* {
    List<Map<String, dynamic>>? last;
    var seen = 0;
    while (true) {
      final rows = await selectRows();
      if (last == null ||
          seen != rows.length ||
          rows.first['id'] != last.first['id']) {
        last = rows;
        seen = rows.length;
        yield rows;
      }
      await Future<void>.delayed(pollInterval);
    }
  }

  @override
  Future<int?> unreadCount() async {
    final data = await _api.get('/api/v1/notifications/unread-count');
    if (data is! Map<String, dynamic>) return null;
    final unread = data['unread'];
    return unread is num ? unread.toInt() : int.tryParse('$unread');
  }

  @override
  Future<void> updateReadAt(String id, DateTime at) async {
    await _api.post('/api/v1/notifications/$id/read');
  }

  @override
  Future<void> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
  }) async {
    await _api.post('/api/v1/notifications/devices', body: {
      'token': token,
      'platform': platform == 'ios' || platform == 'web' ? platform : 'android',
    });
  }

  @override
  Future<void> deleteDeviceToken(String token) async {
    await _api
        .delete('/api/v1/notifications/devices/${Uri.encodeComponent(token)}');
  }
}
