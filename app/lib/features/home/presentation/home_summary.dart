import '../../../l10n/generated/app_localizations.dart';
import '../domain/entities/home_overview.dart';

/// The two short strings the home screen builds from numbers: what today's
/// session is, and how far through the week the ring is.
///
/// They were private methods on a 27KB screen, so the only way to check them
/// was to pump the whole page. They are plain functions over the data, with the
/// words still coming from the language, and they live here.

/// "45 min • 4 exercises", leaving out whatever is not known. The words and
/// their order come from the language: Arabic reads "45 دقيقة · 4 تمارين".
String todaySummary(AppLocalizations l, TodayWorkout? today) {
  if (today == null) return l.homeNothingToday;
  final minutes = today.durationMinutes;
  final exercises = today.exerciseCount;
  if (minutes == null && exercises <= 0) return l.homeSessionToCome;
  if (minutes == null) return l.homeExercisesOnly(exercises);
  if (exercises <= 0) return l.homeMinutesOnly(minutes);
  return l.homeFactLine(minutes, exercises);
}

/// The ring's own number, or a dash when there is no weekly target to divide
/// by: a percentage of nothing is not a number worth showing.
String percentLabel(double? fraction) {
  if (fraction == null) return '--';
  return '${(fraction * 100).round()}%';
}
