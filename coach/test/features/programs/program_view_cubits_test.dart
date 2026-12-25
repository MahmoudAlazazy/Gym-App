import 'package:fit_club_coach/features/programs/presentation/program_view_cubits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('the week strip', () {
    test('opens on the first week with nothing unfolded', () async {
      final cubit = ProgramWeekCubit();
      expect(cubit.state.week, 1);
      expect(cubit.state.openDay, isNull);
      expect(cubit.state.closed, isFalse);
      expect(cubit.state.openDayFor(3), 3);
      await cubit.close();
    });

    test('the arrows stop at the ends of the programme', () async {
      final cubit = ProgramWeekCubit();
      cubit.back();
      expect(cubit.state.week, 1);
      for (var i = 0; i < 10; i++) {
        cubit.on(4);
      }
      expect(cubit.state.week, 4);
      await cubit.close();
    });

    test('a day opens, and the same day tapped again closes it', () async {
      final cubit = ProgramWeekCubit();
      cubit.toggleDay(2, openDay: cubit.state.openDayFor(1));
      expect(cubit.state.openDayFor(1), 2);
      cubit.toggleDay(2, openDay: cubit.state.openDayFor(1));
      expect(cubit.state.closed, isTrue);
      expect(cubit.state.openDayFor(1), -1);
      await cubit.close();
    });

    test('the open day stays with him across weeks', () async {
      final cubit = ProgramWeekCubit();
      cubit.toggleDay(4, openDay: 1);
      cubit.on(6);
      expect(cubit.state.week, 2);
      expect(cubit.state.openDayFor(1), 4);
      await cubit.close();
    });
  });

  group('the programmes list', () {
    test('opens newest first, everything, no search', () async {
      final cubit = ProgramListCubit();
      expect(cubit.state.newestFirst, isTrue);
      expect(cubit.state.query, '');
      expect(cubit.state.filter, ProgramListFilter.all);
      await cubit.close();
    });

    test('sorting, searching and the chips each move one thing', () async {
      final cubit = ProgramListCubit();
      cubit.sortNewest(false);
      expect(cubit.state.newestFirst, isFalse);
      cubit.search('push');
      expect(cubit.state.query, 'push');
      cubit.clearSearch();
      expect(cubit.state.query, '');
      cubit.pickFilter(ProgramListFilter.expired);
      expect(cubit.state.filter, ProgramListFilter.expired);
      await cubit.close();
    });
  });
}
