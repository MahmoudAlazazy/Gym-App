import 'package:gym_app/l10n/generated/app_localizations.dart';

/// A timestamp a person reads, not a row dump.
///
/// Today and yesterday carry the day word and the time; anything older carries
/// the day and the month. [now] is passed in so the rule is testable without
/// waiting for a clock.
String notificationTime(AppLocalizations l, DateTime at, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final day = DateTime(at.year, at.month, at.day);
  final difference = today.difference(day).inDays;
  final time = '${_two(at.hour)}:${_two(at.minute)}';
  if (difference == 0) return '${l.todayWord} $time';
  if (difference == 1) return '${l.yesterdayWord} $time';
  return '${at.day} ${_month(l, at.month)}';
}

String _two(int v) => v.toString().padLeft(2, '0');

String _month(AppLocalizations l, int month) => switch (month) {
      1 => l.month1,
      2 => l.month2,
      3 => l.month3,
      4 => l.month4,
      5 => l.month5,
      6 => l.month6,
      7 => l.month7,
      8 => l.month8,
      9 => l.month9,
      10 => l.month10,
      11 => l.month11,
      _ => l.month12,
    };
