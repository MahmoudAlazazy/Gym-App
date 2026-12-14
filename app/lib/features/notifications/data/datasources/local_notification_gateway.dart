import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The phone's notification surface, behind one small object.
///
/// Two things are ever done with it: ask once, at a moment that makes sense,
/// and show a line while the app is open. Delivery while the app is closed is
/// the push service's job, not this file's.
class LocalNotificationGateway {
  LocalNotificationGateway({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _channelId = 'fit_club_updates';
  static const _channelName = 'FIT CLUB';
  static const _channelDescription =
      'Decisions on your coach application and your membership.';

  /// One channel, created on first use, carrying his app's name instead of the
  /// default one, and with nothing requested while the app is starting.
  Future<void> _prepare() async {
    if (_ready) return;
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  /// Android 13 and later answer true or false. Older versions return null and
  /// already allow notifications, which is why null reads as yes there.
  Future<bool> requestPermission() async {
    await _prepare();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? true;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    // A platform with no notification surface to ask about.
    return false;
  }

  Future<void> show({
    required int id,
    required String title,
    String? body,
  }) async {
    await _prepare();
    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
