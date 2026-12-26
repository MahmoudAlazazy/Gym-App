import 'dart:ui';

import 'package:flutter/foundation.dart';

/// One failure the app decided not to show a person.
class LogRecord {
  LogRecord(this.context, this.error, this.stack, this.at);

  /// Where it happened: the file and the thing it was doing.
  final String context;
  final Object error;
  final StackTrace? stack;
  final DateTime at;

  @override
  String toString() => '$at $context: $error';
}

/// Where a failure goes when there is no screen for it.
///
/// Thirty-three places in this app caught an error, kept the last good state and
/// said nothing: the person saw "nothing happened" and nobody could tell why the
/// save failed on their phone. A caught error is still information, so it lands
/// here: kept in a short ring buffer that a support report can read, printed in
/// debug builds, and handed to [onError] when the app has somewhere to send it
/// (Crashlytics, Sentry, the API's own log endpoint).
///
/// The hook is the seam, deliberately empty: nothing leaves the phone today, and
/// wiring a reporter is one assignment in [install] instead of an edit in
/// thirty-three places.
abstract final class AppLog {
  /// The most recent failures, newest last. Bounded: a log that grows without a
  /// limit is a leak.
  static final List<LogRecord> _recent = <LogRecord>[];
  static const int _keep = 200;

  /// Set by the app when it has a reporter. Null means "keep it on the phone".
  static void Function(LogRecord record)? onError;

  /// A failure that was caught and handled: the app kept going, and this is what
  /// happened.
  static void warn(String context, Object error, [StackTrace? stack]) {
    final record = LogRecord(context, error, stack, DateTime.now());
    _recent.add(record);
    if (_recent.length > _keep) _recent.removeRange(0, _recent.length - _keep);
    if (kDebugMode) {
      debugPrint('caught in $context: $error');
    }
    onError?.call(record);
  }

  /// Everything kept so far, oldest first. What a "send a report" button reads.
  static List<LogRecord> get recent => List<LogRecord>.unmodifiable(_recent);

  /// Takes over the two errors nobody catches: a build that threw, and an error
  /// that escaped the zone. Without this they only reach the console of a debug
  /// build, which is not there when the coach is at the gym.
  static void install() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      warn('flutter', details.exception, details.stack);
      previous?.call(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      warn('zone', error, stack);
      return true;
    };
  }

  @visibleForTesting
  static void clear() => _recent.clear();
}
