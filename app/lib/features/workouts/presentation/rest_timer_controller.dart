import 'dart:async';
import 'package:flutter/foundation.dart';

/// The rest between sets: how long is left, how long the rest is, when it ends,
/// and the half-second tick that keeps the clock honest.
///
/// It was nine setState calls on the screen, and it is the part of that page
/// that has to be right: a rest read from the wall clock survives a locked
/// screen, and a rest that counted ticks does not.
class RestTimerController extends ChangeNotifier {
  RestTimerController({
    required this.now,
    this.onScheduleAlarm,
    this.onCancelAlarm,
    this.onRing,
  });

  /// The clock. The screen passes its own, so a test can move time.
  final DateTime Function() now;

  /// Schedules the notification that will speak on a lock screen, when the page
  /// has one. The page owns the words, which come from its language table.
  final void Function(DateTime endsAt)? onScheduleAlarm;

  /// Cancels that notification: a rest he skipped must not ring later.
  final VoidCallback? onCancelAlarm;

  /// The bell at the end of a rest.
  final VoidCallback? onRing;

  int restLeft = 0;
  int restTotal = 0;
  DateTime? endsAt;

  Timer? _tick;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _tick?.cancel();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  /// Starts a rest of [seconds]. Zero or less is not a rest.
  void begin(int seconds) {
    if (seconds <= 0) return;
    _tick?.cancel();
    final end = now().add(Duration(seconds: seconds));
    _change(() {
      restTotal = seconds;
      endsAt = end;
      restLeft = seconds;
    });
    onScheduleAlarm?.call(end);
    _tick =
        Timer.periodic(const Duration(milliseconds: 500), (_) => _tickRest());
  }

  void _tickRest() {
    if (_disposed) {
      _tick?.cancel();
      return;
    }
    final end = endsAt;
    if (end == null) return;
    final left = end.difference(now()).inMilliseconds;
    if (left <= 0) {
      _tick?.cancel();
      _change(() {
        restLeft = 0;
        endsAt = null;
      });
      onRing?.call();
      return;
    }
    final seconds = (left / 1000).ceil();
    if (seconds != restLeft) _change(() => restLeft = seconds);
  }

  void skip() {
    _tick?.cancel();
    onCancelAlarm?.call();
    _change(() {
      restLeft = 0;
      endsAt = null;
    });
  }

  /// A rest length he picks replaces the one running, and is remembered for the
  /// next set of this exercise. [remember] hands the length to the page, which
  /// writes it on the exercise and in the saved preference.
  void chooseLength(int seconds, {void Function(int length)? remember}) {
    final length = seconds.clamp(15, 600);
    remember?.call(length);
    if (endsAt != null) {
      begin(length);
    } else {
      _change(() {
        restTotal = length;
        restLeft = 0;
      });
    }
  }

  /// The two buttons that move the rest by a quarter of a minute.
  void nudge(int delta, {required int fallbackSeconds}) {
    final base = endsAt != null
        ? restLeft
        : (restTotal == 0 ? fallbackSeconds : restTotal);
    chooseLength(base + delta);
  }

  /// The length saved for this exercise, when the page reads it back.
  void adopt(int seconds) => _change(() => restTotal = seconds);
}
