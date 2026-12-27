import '../../../l10n/generated/app_localizations.dart';
import '../../../core/utils/week_days.dart';
import '../domain/entities/week_plan.dart';

/// The three strings a session row is built from: its name in the page's
/// language, its "45 min · 4 exercises" line, and the day it falls on.
///
/// They were private methods on the plan screen. The words still come from the
/// language; what is left here is the choice of which word.

/// The session's name in the language the page is speaking: the Arabic name the
/// server holds when there is one, otherwise what the coach wrote himself. A
/// session with neither falls back to the word for "session", never to English.
String sessionName(PlanSession session, AppLocalizations l) {
  final arabic = l.localeName.startsWith('ar');
  final name = session.titleIn(arabic) ?? session.labelIn(arabic);
  if (name != null && name.trim().isNotEmpty) return name.trim();
  return l.sessionWord;
}

String? sessionSummary(PlanSession session, AppLocalizations l) {
  final minutes = session.durationMinutes;
  final exercises = session.exerciseCount;
  if (minutes == null && exercises <= 0) return null;
  if (minutes == null) return l.homeExercisesOnly(exercises);
  if (exercises <= 0) return l.homeMinutesOnly(minutes);
  return l.homeFactLine(minutes, exercises);
}

String sessionDayLine(DateTime date, AppLocalizations l) =>
    '${WeekDays.shortFor(l, date)} ${date.day}';
