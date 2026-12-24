import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../domain/water_reminders.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
/// The schedule is a rolling week of one-shot alarms rather than one daily
/// repeat, because a repeat cannot skip a single day: cancelling it to respect
/// a finished day would cancel tomorrow too. A week is the compromise: two days
/// meant the reminders went quiet for anyone who did not open the app over a
/// weekend, and the whole point of a reminder is that it does not need the app
/// to be opened.
class WaterReminder implements WaterReminders {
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

  /// A week of alarms: 56 slots, well inside what Android will hold, so the
  /// reminders keep arriving through a weekend without the app being opened.
  static const int horizonDays = 7;

  /// One id per slot, and no two slots share one. The day of the month is
  /// deliberately not part of it: 16 at 19:00 and 17 at 09:00 used to land on
  /// the same id, so arming tomorrow quietly replaced tonight's reminder. The
  /// id is the offset inside the horizon, so the same slot always gets the same
  /// id and a re-arm replaces it instead of adding a second one.
  static int idFor(int dayOffset, int hour) => 4100 + dayOffset * 24 + hour;

  bool _ready = false;

  /// Set once the app has asked for the notification permission, so a refusal
  /// is respected: it asks on the first run, not on every launch.
  static const String _askedKey = 'water_reminder_permission_asked';

  /// Set once the alarms written by the first id scheme are gone. That scheme
  /// was `4100 + day * 10 + hour`, so its ids cannot be derived from the new
  /// ones and they have to be swept by name, once.
  static const String _legacySweepKey = 'water_reminder_legacy_sweep_v2';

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
  }) =>
      plan(cups: cups, goal: goal, now: now).map((s) => s.at).toList();

  /// The same list with the id each alarm will be filed under.
  static List<WaterSlot> plan({
    required int cups,
    required int goal,
    required DateTime now,
  }) {
    final out = <WaterSlot>[];
    final reachedToday = cups >= goal;
    final midnight = DateTime(now.year, now.month, now.day);
    for (var day = 0; day < horizonDays; day++) {
      final date = midnight.add(Duration(days: day));
      if (day == 0 && reachedToday) continue;
      for (final hour in hours) {
        final at = DateTime(date.year, date.month, date.day, hour);
        if (at.isAfter(now)) {
          out.add(WaterSlot(at: at, id: idFor(day, hour)));
        }
      }
    }
    return out;
  }

  /// The permission the reminders live on, asked the first time the app
  /// reaches home rather than when he happens to touch a cup: a reminder he
  /// never hears about is the same as no reminder. A refusal is final until the
  /// phone's own settings change it, so it is not asked again.
  @override
  Future<bool> askOnFirstRun() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_askedKey) ?? false) return await notificationsEnabled();
    final granted = await ensurePermission();
    await prefs.setBool(_askedKey, true);
    return granted;
  }

  /// The ids the first version of this class wrote, removed once. Without this
  /// an install that upgrades keeps firing alarms nothing can cancel: they are
  /// filed under numbers the current scheme never touches.
  Future<void> _sweepLegacyIds() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_legacySweepKey) ?? false) return;
    for (var day = 1; day <= 31; day++) {
      for (final hour in hours) {
        await _plugin.cancel(4100 + day * 10 + hour % 24);
      }
    }
    await prefs.setBool(_legacySweepKey, true);
  }

  /// Whether the system will show what is scheduled. A reminder that is armed
  /// while this is false is held by Android and never shown, so the card says
  /// so rather than letting him wonder.
  Future<bool> notificationsEnabled() async {
    await _prepare();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.areNotificationsEnabled() ?? true;
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final options = await ios.checkPermissions();
      return options?.isEnabled ?? true;
    }
    return true;
  }

  /// Clears what is set and arms the next two days, unless today is finished.
  @override
  Future<void> sync({
    required int cups,
    required int goal,
    DateTime? now,
  }) async {
    await _prepare();
    // Exactly the ids this version can have written, so a re-arm replaces the
    // old set instead of stacking a second one on top of it.
    for (var day = 0; day < horizonDays; day++) {
      for (final hour in hours) {
        await _plugin.cancel(idFor(day, hour));
      }
    }
    await _sweepLegacyIds();
    final at = now ?? DateTime.now();
    for (final slot in plan(cups: cups, goal: goal, now: at)) {
      await _plugin.zonedSchedule(
        slot.id,
        'وقت الماية',
        'اشرب كوب مية دلوقتي.',
        tz.TZDateTime.from(slot.at, tz.local),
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

/// One alarm: the wall-clock moment it lands and the id it is filed under.
class WaterSlot {
  const WaterSlot({required this.at, required this.id});

  final DateTime at;
  final int id;

  @override
  bool operator ==(Object other) =>
      other is WaterSlot && other.at == at && other.id == id;

  @override
  int get hashCode => Object.hash(at, id);

  @override
  String toString() => 'WaterSlot($at, #$id)';
}
