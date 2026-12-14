import '../../l10n/generated/app_localizations.dart';

/// Every counted noun the coach sees, said the way Arabic counts it.
///
/// One place, so the next screen inherits the rule instead of inventing a
/// string: 0 has its own form ("مفيش جلسات"), 1 is singular, 2 is the dual,
/// 3 to 10 is the plural, and 11 and up goes back to the singular accusative.
/// The count itself is a placeholder, so the same call also covers English.
abstract final class CountLabel {
  static String clients(AppLocalizations l, int count) => l.tileClients(count);

  static String sessionsToday(AppLocalizations l, int count) => l.tileSessions(count);

  static String newMessages(AppLocalizations l, int count) => l.tileMessages(count);

  static String mealsInLibrary(AppLocalizations l, int count) => l.tileMeals(count);

  static String sessionsThisWeek(AppLocalizations l, int count) => l.countSessionsWeek(count);

  static String unread(AppLocalizations l, int count) => l.countUnread(count);

  static String weeks(AppLocalizations l, int count) => l.weeksCount(count);
}
