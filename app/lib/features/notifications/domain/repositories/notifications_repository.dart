import '../entities/app_notification.dart';

/// Reading his own notifications, marking one read, and the device token that
/// lets a decision reach the phone when the app is closed.
abstract interface class NotificationsRepository {
  /// Newest first. RLS already limits the rows to his own, so there is no user
  /// filter here on purpose.
  Future<List<AppNotification>> list();

  /// Live rows while the app is open, newest first.
  Stream<List<AppNotification>> watch();

  /// The server's unread count, or null when it cannot be asked.
  Future<int?> unreadCount();

  /// Marks one read. Only read_at is written: the row is not the client's to
  /// rewrite, and the database refuses a full-row update.
  Future<void> markRead(String id);

  /// Stores this phone's push token for [userId], replacing an older token from
  /// the same phone so one phone cannot accumulate rows.
  Future<void> saveDeviceToken({
    required String userId,
    required String token,
    required String platform,
  });

  /// Drops a token on sign out, so a shared phone stops receiving the last
  /// person's decisions.
  Future<void> forgetDeviceToken(String token);
}
