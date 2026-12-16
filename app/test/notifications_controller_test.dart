import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/notifications/data/datasources/notifications_gateway.dart';
import 'package:gym_app/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:gym_app/features/notifications/domain/entities/app_notification.dart';
import 'package:gym_app/features/notifications/presentation/notifications_controller.dart';

/// The bell, the badge and the list, without a server: newest first, the count
/// following the same rows, a mark-read that writes read_at and nothing else,
/// and a live decision landing while the list is open.

class _Gateway implements NotificationsGateway {
  @override
  Future<int?> unreadCount() async => null;

  _Gateway(this.rows);

  List<Map<String, dynamic>> rows;
  final StreamController<List<Map<String, dynamic>>> live = StreamController();
  final List<String> markedRead = [];
  final List<Map<String, dynamic>> updates = [];
  final List<Map<String, dynamic>> tokens = [];
  final List<String> deletedTokens = [];
  bool updateFails = false;

  /// Closes the fake's live feed; every test that watches calls this.
  void close() => live.close();

  @override
  Future<List<Map<String, dynamic>>> selectRows() async => rows;

  @override
  Stream<List<Map<String, dynamic>>> watchRows() => live.stream;

  @override
  Future<void> updateReadAt(String id, DateTime at) async {
    markedRead.add(id);
    updates.add(readAtPayload(at));
    if (updateFails) throw StateError('refused');
    rows = [
      for (final r in rows)
        if (r['id'] == id) {...r, 'read_at': at.toIso8601String()} else r,
    ];
  }

  @override
  Future<void> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
  }) async {
    tokens.add({'user_id': userId, 'token': token, 'platform': platform});
  }

  @override
  Future<void> deleteDeviceToken(String token) async =>
      deletedTokens.add(token);
}

Map<String, dynamic> row(String id, String kind,
        {String? readAt, String? body}) =>
    {
      'id': id,
      'kind': kind,
      'title': 'English fallback',
      'body': body,
      'application_id': null,
      'subscription_id': null,
      'read_at': readAt,
      'created_at': '2026-12-14T00:00:0${id}Z',
    };

void main() {
  test('the list is newest first and the count comes from the same rows',
      () async {
    final gateway = _Gateway([
      row('2', 'application_approved'),
      row('1', 'subscription_approved', readAt: '2026-12-13T00:00:00Z'),
    ]);
    final controller = NotificationsController(
        repository: NotificationsRepositoryImpl(gateway));
    await controller.load();

    expect(controller.items.map((n) => n.id), ['2', '1']);
    expect(controller.unreadCount, 1);
    expect(controller.hasUnread, isTrue);
  });

  test('marking one read writes read_at alone and moves the badge', () async {
    final gateway = _Gateway([row('1', 'application_approved')]);
    final controller = NotificationsController(
        repository: NotificationsRepositoryImpl(gateway));
    await controller.load();
    expect(controller.unreadCount, 1);

    await controller.markRead('1');
    expect(controller.unreadCount, 0);
    expect(gateway.markedRead, ['1']);
    // The payload is one key. The row is not his to rewrite and the database
    // refuses a full-row update.
    expect(gateway.updates.single.keys, ['read_at']);
    expect(readAtPayload(DateTime.utc(2026, 12, 14)).keys, ['read_at']);
  });

  test('a refused mark-read puts the unread state back', () async {
    final gateway = _Gateway([row('1', 'application_approved')])
      ..updateFails = true;
    final controller = NotificationsController(
        repository: NotificationsRepositoryImpl(gateway));
    await controller.load();

    await controller.markRead('1');
    expect(controller.unreadCount, 1);
    expect(controller.failure, isNotNull);
  });

  test('a decision that lands while the list is open arrives by itself',
      () async {
    final gateway = _Gateway(
        [row('1', 'application_approved', readAt: '2026-12-13T00:00:00Z')]);
    addTearDown(gateway.close);
    final controller = NotificationsController(
        repository: NotificationsRepositoryImpl(gateway));
    await controller.load();
    controller.watch();
    expect(controller.unreadCount, 0);

    gateway.live.add([
      row('2', 'subscription_rejected', body: 'The photo was cut off'),
      row('1', 'application_approved', readAt: '2026-12-13T00:00:00Z'),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.unreadCount, 1);
    expect(controller.items.first.kind, NotificationKind.subscriptionRejected);
    expect(controller.items.first.body, 'The photo was cut off');
  });

  test('a kind this build does not know still shows the row it was given', () {
    final n = notificationFromRow(row('1', 'something_new'));
    expect(n.kind, NotificationKind.unknown);
    expect(n.title, 'English fallback');
  });

  test('the four decision kinds are the ones the database writes', () {
    expect(NotificationKind.parse('application_approved'),
        NotificationKind.applicationApproved);
    expect(NotificationKind.parse('application_rejected'),
        NotificationKind.applicationRejected);
    expect(NotificationKind.parse('subscription_approved'),
        NotificationKind.subscriptionApproved);
    expect(NotificationKind.parse('subscription_rejected'),
        NotificationKind.subscriptionRejected);
    expect(NotificationKind.parse(null), NotificationKind.unknown);
  });

  test('a token is stored per phone and removed on sign out', () async {
    final gateway = _Gateway(const []);
    final repo = NotificationsRepositoryImpl(gateway);
    await repo.saveDeviceToken(
        userId: 'u1', token: 'tok-1', platform: 'android');
    expect(gateway.tokens.single,
        {'user_id': 'u1', 'token': 'tok-1', 'platform': 'android'});

    await repo.forgetDeviceToken('tok-1');
    expect(gateway.deletedTokens, ['tok-1']);
  });

  test('with no backend the screen is told, and nothing pretends to load',
      () async {
    final controller = NotificationsController();
    await controller.load();
    expect(controller.isDemo, isTrue);
    expect(controller.items, isEmpty);
  });
}
