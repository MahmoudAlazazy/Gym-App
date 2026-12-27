import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/presentation/plan_session_text.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

void main() {
  late AppLocalizations en;
  late AppLocalizations ar;
  setUpAll(() async {
    en = await AppLocalizations.delegate.load(const Locale('en'));
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
  });

  PlanSession session({
    String? title,
    String? titleAr,
    String? label,
    int? minutes,
    int exercises = 0,
  }) =>
      PlanSession(
        date: DateTime(2026, 12, 20),
        dayOfWeek: 7,
        title: title,
        titleAr: titleAr,
        label: label,
        durationMinutes: minutes,
        exerciseCount: exercises,
      );

  test('the session name follows the language of the page', () {
    final s = session(title: 'Push day', titleAr: 'يوم الدفع');
    expect(sessionName(s, en), 'Push day');
    expect(sessionName(s, ar), 'يوم الدفع');
  });

  test('a coach label stands in when there is no title', () {
    expect(sessionName(session(label: 'Rest'), en), 'Rest');
  });

  test('a session with no name at all gets the word for session', () {
    expect(sessionName(session(), en), en.sessionWord);
    expect(sessionName(session(title: '   '), en), en.sessionWord);
  });

  test('the summary line counts minutes and exercises', () {
    expect(sessionSummary(session(minutes: 45, exercises: 4), en),
        en.homeFactLine(45, 4));
    expect(sessionSummary(session(minutes: 45), en), en.homeMinutesOnly(45));
    expect(sessionSummary(session(exercises: 3), en), en.homeExercisesOnly(3));
    expect(sessionSummary(session(), en), isNull);
  });

  test('the day line carries the day and its date', () {
    final day = sessionDayLine(DateTime(2026, 12, 20), en);
    expect(day, contains('20'));
    expect(day, isNot(contains('2026')));
  });
}
