import '../../domain/entities/app_notification.dart';

/// What the notifications repository needs from the outside world, as an
/// interface so the read, the mark-read and the token paths can be tested
/// without a server.
abstract interface class NotificationsGateway {
  Future<List<Map<String, dynamic>>> selectRows();

  Stream<List<Map<String, dynamic>>> watchRows();

  /// The number of unread rows the server counts for this account, or null when
  /// the backend cannot answer it. A badge for more rows than the list holds has
  /// to come from the server, not from counting one page of it.
  Future<int?> unreadCount() async => null;

  /// Writes read_at, and nothing else.
  Future<void> updateReadAt(String id, DateTime at);

  Future<void> upsertDeviceToken({
    required String userId,
    required String token,
    required String platform,
  });

  Future<void> deleteDeviceToken(String token);
}

/// Maps one row, in one place, so the read and the live stream cannot drift.
AppNotification notificationFromRow(Map<String, dynamic> row) =>
    AppNotification(
      id: row['id'] as String,
      kind: NotificationKind.parse(row['kind'] as String?),
      title: (row['title'] as String?) ?? '',
      body: row['body'] as String?,
      applicationId: row['application_id'] as String?,
      subscriptionId: row['subscription_id'] as String?,
      readAt: row['read_at'] == null
          ? null
          : DateTime.parse(row['read_at'] as String).toLocal(),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    );

/// The exact body of the mark-read update. One key, by design.
Map<String, dynamic> readAtPayload(DateTime at) =>
    {'read_at': at.toUtc().toIso8601String()};
