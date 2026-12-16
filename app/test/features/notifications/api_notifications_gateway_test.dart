import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/notifications/data/datasources/api_notifications_gateway.dart';
import 'package:gym_app/features/notifications/data/datasources/notifications_gateway.dart';
import 'package:gym_app/features/notifications/domain/entities/app_notification.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

ApiNotificationsGateway _gateway() => ApiNotificationsGateway(
      ApiClient(
        tokenStore: InMemoryTokenStore(),
        baseUrl: 'https://api.example.test',
        httpClient: MockClient((request) async {
          http.Response ok(Object data) =>
              http.Response(jsonEncode({'data': data}), 200,
                  headers: {'content-type': 'application/json'});
          final path = request.url.path;
          if (path == '/api/v1/notifications' && request.method == 'GET') {
            return ok({
              'items': [
                {
                  'id': 'n1',
                  'kind': 'subscription_approved',
                  'title': 'Subscription approved',
                  'body': 'Your coach approved it.',
                  'data': {'subscription_id': 's1'},
                  'read_at': null,
                  'created_at': '2026-12-14T18:00:00Z',
                },
              ],
            });
          }
          if (path == '/api/v1/notifications/n1/read') {
            _sent.add('read n1');
            return ok({
              'notification': {'id': 'n1'}
            });
          }
          if (path == '/api/v1/notifications/devices' &&
              request.method == 'POST') {
            _sent.add(request.body);
            return ok({'status': 'registered'});
          }
          if (request.method == 'DELETE' &&
              path.startsWith('/api/v1/notifications/devices/')) {
            _sent.add('delete ${request.url.pathSegments.last}');
            return ok({'status': 'removed'});
          }
          return http.Response('{}', 404);
        }),
      ),
      pollInterval: const Duration(minutes: 5),
    );

void main() {
  setUp(_sent.clear);

  test('a row becomes the app notification, with the decision id out of data',
      () async {
    final rows = await _gateway().selectRows();
    final notification = notificationFromRow(rows.single);
    expect(notification.kind, NotificationKind.subscriptionApproved);
    expect(notification.title, 'Subscription approved');
    expect(notification.subscriptionId, 's1');
    expect(notification.readAt, isNull);
  });

  test('marking read calls the read route and nothing else', () async {
    await _gateway().updateReadAt('n1', DateTime(2026, 12, 14));
    expect(_sent.single, 'read n1');
  });

  test(
      'a device token is registered with its platform, and removed on sign out',
      () async {
    final gateway = _gateway();
    await gateway.upsertDeviceToken(
        userId: 'u1', token: 'tok-1234567890', platform: 'ios');
    await gateway.deleteDeviceToken('tok-1234567890');
    expect(jsonDecode(_sent.first)['platform'], 'ios');
    expect(_sent.last, 'delete tok-1234567890');
  });

  test('the live list emits the first read', () async {
    final emissions = await _gateway().watchRows().take(1).toList();
    expect(emissions.single.single['id'], 'n1');
  });
}
