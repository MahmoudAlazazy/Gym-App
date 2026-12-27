import 'package:fit_club_coach/features/programs/domain/training_program.dart';
import 'package:fit_club_coach/features/programs/presentation/program_draft_cubit.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:flutter_test/flutter_test.dart';

const _push = CoachSession(id: 's1', title: 'Push');

void main() {
  test('a new programme opens on four weeks, the first one open', () async {
    final cubit = ProgramDraftCubit();
    expect(cubit.state.weeks, 4);
    expect(cubit.state.week, 1);
    expect(cubit.state.days, isEmpty);
    expect(cubit.state.saving, isFalse);
    await cubit.close();
  });

  test('an existing programme opens on its own weeks and days', () async {
    final cubit = ProgramDraftCubit(
      program: const TrainingProgram(
        id: 'p1',
        title: 'Strength',
        weeks: 6,
        days: [ProgramDay(weekIndex: 2, dayOfWeek: 3, label: 'Push', workoutId: 's1')],
      ),
    );
    expect(cubit.state.weeks, 6);
    expect(cubit.day(2, 3).label, 'Push');
    expect(cubit.day(1, 1).label, isNull);
    await cubit.close();
  });

  test('a session put on a day lands in the open week', () async {
    final cubit = ProgramDraftCubit()..openWeek(2);
    cubit.setDay(4, _push);
    final day = cubit.day(2, 4);
    expect(day.workoutId, 's1');
    expect(day.label, 'Push');
    expect(cubit.state.days.keys, ['2-4']);
    await cubit.close();
  });

  test('choosing rest empties the day again', () async {
    final cubit = ProgramDraftCubit();
    cubit.setDay(1, _push);
    expect(cubit.state.days, isNotEmpty);
    cubit.setDay(1, null);
    expect(cubit.state.days, isEmpty);
    expect(cubit.day(1, 1).workoutId, isNull);
    await cubit.close();
  });

  test('weeks stop at one and at fifty-two', () async {
    final cubit = ProgramDraftCubit();
    cubit.fewerWeeks();
    cubit.fewerWeeks();
    cubit.fewerWeeks();
    expect(cubit.state.weeks, 1);
    for (var i = 0; i < 60; i++) {
      cubit.moreWeeks();
    }
    expect(cubit.state.weeks, 52);
    await cubit.close();
  });

  test('a shorter programme pulls the open week back with it', () async {
    final cubit = ProgramDraftCubit()..openWeek(4);
    cubit.fewerWeeks();
    expect(cubit.state.weeks, 3);
    expect(cubit.state.week, 3);
    await cubit.close();
  });
}
