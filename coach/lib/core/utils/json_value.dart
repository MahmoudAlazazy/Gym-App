import 'package:flutter/foundation.dart';

import 'app_clock.dart';

/// Reading the API's JSON in one place.
///
/// Every repository used to decode the same three things by hand: a date that
/// may arrive as an ISO string or not at all, a number that may arrive as text,
/// and a field that reads as one line but is stored as a list. Twelve copies of
/// that logic drifted: some dates were converted to the phone's zone and some
/// were not, and one of them fell back to "now" where the others returned null.
/// The rules live here now, so a date means the same thing in every feature.
abstract final class JsonValue {
  /// An ISO-8601 timestamp as the phone's local time, or null.
  ///
  /// The API always answers in UTC; a screen shows a person's own clock, so
  /// every date that reaches one goes through [toLocal]. A value that does not
  /// parse is null, never "now": a missing date is missing, and a made-up one
  /// puts a wrong time on the screen.
  static DateTime? date(Object? value) {
    if (value is! String) return null;
    final raw = value.trim();
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  /// A date that a screen cannot do without: [date], or [fallback] (the wall
  /// clock unless a caller says otherwise).
  static DateTime dateOr(Object? value, {DateTime Function()? fallback}) =>
      date(value) ?? (fallback ?? AppClock.now)();

  /// A date without a time of day (a birth date, a day of a programme): parsed
  /// and left as the calendar day it names, not shifted into a zone.
  static DateTime? day(Object? value) {
    if (value is! String) return null;
    final raw = value.trim();
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw.length > 10 ? raw.substring(0, 10) : raw);
  }

  static int? integer(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static double? number(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  /// A field that reads as one line but is stored as a list: the questionnaire
  /// keeps injuries as an array and the client page shows them as a sentence.
  /// An empty array is "nothing reported", not an empty line, so it is null.
  static String? line(Object? value) {
    if (value == null) return null;
    if (value is String) return value.trim().isEmpty ? null : value.trim();
    if (value is List) {
      final parts = value
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .toList();
      return parts.isEmpty ? null : parts.join(', ');
    }
    return null;
  }

  /// A list of JSON objects, and nothing else: what the API's `items` is.
  static List<Map<String, dynamic>> items(Object? data) => data is Map<String, dynamic>
      ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .toList()
      : const <Map<String, dynamic>>[];

  /// True when a debug build should say what it could not read. Release builds
  /// stay quiet; a value that fails to parse is already handled by the null.
  static void warn(String what, Object error, [StackTrace? stack]) {
    if (kDebugMode) debugPrint('$what: $error');
  }
}
