import '../../../../core/error/repository_guard.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_gateway.dart';

/// The notifications repository. The codes matter to the screen: [missingTable]
/// means the notifications table is not on this project yet, which is a
/// different thing from an empty list.
class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this._gateway);

  final NotificationsGateway _gateway;

  static const String missingTable = 'notifications_table_missing';
  static const String notSignedIn = 'not_signed_in';

  @override
  Future<List<AppNotification>> list() async {
    return guardRepository(() async {
      final rows = await _gateway.selectRows();
      return [for (final row in rows) notificationFromRow(row)];
    });
  }

  @override
  Stream<List<AppNotification>> watch() => _gateway
      .watchRows()
      .map((rows) => [for (final row in rows) notificationFromRow(row)]);

  @override
  Future<int?> unreadCount() async {
    try {
      return await _gateway.unreadCount();
    } catch (_) {
      // A count is a badge, not a fact the screen depends on: no answer leaves
      // the badge counting the rows it has.
      return null;
    }
  }

  @override
  Future<void> markRead(String id) async {
    return guardRepository(() async {
      await _gateway.updateReadAt(id, DateTime.now());
    });
  }

  @override
  Future<void> saveDeviceToken({
    required String userId,
    required String token,
    required String platform,
  }) async {
    return guardRepository(() async {
      await _gateway.upsertDeviceToken(
          userId: userId, token: token, platform: platform);
    });
  }

  @override
  Future<void> forgetDeviceToken(String token) async {
    return guardRepository(() async {
      await _gateway.deleteDeviceToken(token);
    });
  }
}
