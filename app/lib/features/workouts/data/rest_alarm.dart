import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The rest, announced when he is not looking at the screen.
///
/// The in-app bell only rings while the page is alive: a locked phone or a trip
/// to another app would end the rest in silence. This schedules one
/// notification at the moment the rest ends and cancels it if he skips or the
/// page closes first, so the shade never holds a rest that already passed.
class RestAlarm {
  RestAlarm({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const int _id = 4700;
  static const String _channelId = 'fit_club_rest';
  static const String _channelName = 'FIT CLUB';
  static const String _channelDescription =
      'Your rest is over while the app is in the background.';
  static const String _icon = 'ic_notification';

  bool _ready = false;

  Future<void> _prepare() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings(_icon),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ));
    _ready = true;
  }

  /// One notification, at [at], replacing any rest already scheduled.
  Future<void> schedule(DateTime at,
      {required String title, required String body}) async {
    await _prepare();
    await _plugin.cancel(_id);
    await _plugin.zonedSchedule(
      _id,
      title,
      body,
      tz.TZDateTime.from(at, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: _icon,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancel() async {
    await _prepare();
    await _plugin.cancel(_id);
  }
}
