import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The every-two-hours nudge to drink, as the phone's own notifications.
///
/// Nothing here needs a server: the phone holds the schedule, so it fires with
/// the app closed, with no connection, and without a push service. Two rules
/// shape the plan:
///
///  * the day is Cairo's, and the reminders run 09:00 to 23:00, one every two
///    hours: nine, eleven, thirteen, fifteen, seventeen, nineteen, twenty-one,
///    twenty-three;
///  * once he reaches his eight cups the rest of today's are dropped, and
///    tomorrow's are armed again the next time the app runs.
///
/// The schedule is a rolling two days of one-shot alarms rather than one daily
/// repeat, because a repeat cannot skip a single day: cancelling it to respect
/// a finished day would cancel tomorrow too. The cost is that if he never opens
/// the app for two days the reminders stop until he does.
class WaterReminder {
  WaterReminder({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// The app's own white monogram, the one the other notifications use.
  static const String _icon = 'ic_notification';
  static const String _channelId = 'fit_club_water';
  static const String _channelName = 'Water reminders';
  static const String _channelDescription =
      'A nudge to drink, every two hours from 9am to 11pm.';

  static const String zone = 'Africa/Cairo';

  /// The hours a reminder can land on, on Cairo time.
  static const List<int> hours = [9, 11, 13, 15, 17, 19, 21, 23];

  /// Two days of alarms, so a day he does not open the app still has tomorrow
  /// covered.
  static const int horizonDays = 2;

  static int _idFor(DateTime at) => 4100 + at.day * 10 + at.hour % 24;

  bool _ready = false;

  /// Every alarm this class could have set, so a re-arm can clear them all.
  static const int _firstId = 4100;
  static const int _lastId = 4131;

  Future<void> _prepare() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(zone));
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  /// Android 13 and later ask; older versions already allow it.
  Future<bool> ensurePermission() async {
    await _prepare();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null)
      return await android.requestNotificationsPermission() ?? true;
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
              alert: true, badge: true, sound: true) ??
          false;
    }
    return false;
  }

  /// The moments a reminder should land, from [now] forward. Empty when the
  /// goal is already reached: today is done, and tomorrow's slots come back
  /// because the horizon rolls over.
  static List<DateTime> slots({
    required int cups,
    required int goal,
    required DateTime now,
  }) {
    final out = <DateTime>[];
    final reachedToday = cups >= goal;
    for (var day = 0; day < horizonDays; day++) {
      final date =
          DateTime(now.year, now.month, now.day).add(Duration(days: day));
      if (day == 0 && reachedToday) continue;
      for (final hour in hours) {
        final at = DateTime(date.year, date.month, date.day, hour);
        if (at.isAfter(now)) out.add(at);
      }
    }
    return out;
  }

  /// Clears what is set and arms the next two days, unless today is finished.
  Future<void> sync({
    required int cups,
    required int goal,
    DateTime? now,
  }) async {
    await _prepare();
    for (var id = _firstId; id <= _lastId; id++) {
      await _plugin.cancel(id);
    }
    final at = now ?? DateTime.now();
    for (final slot in slots(cups: cups, goal: goal, now: at)) {
      await _plugin.zonedSchedule(
        _idFor(slot),
        'وقت الماية',
        'اشرب كوب مية دلوقتي.',
        tz.TZDateTime.from(slot, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            icon: _icon,
            // The buzz he asked for, without a sound that interrupts a room.
            enableVibration: true,
            playSound: false,
          ),
          iOS: DarwinNotificationDetails(
              presentSound: false, presentBanner: true),
        ),
        // Inexact on purpose: an exact alarm needs the special permission on
        // Android 12 and later, and a nudge that lands a few minutes late is
        // still a nudge. Nothing here is a clock he is timing.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        // Only used by the iOS path, where the wall-clock time is what he set.
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }
}
