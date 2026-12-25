import 'package:flutter_bloc/flutter_bloc.dart';

/// Which week of a programme is open, and which day of it is unfolded.
class ProgramWeekState {
  const ProgramWeekState({this.week = 1, this.openDay, this.closed = false});

  final int week;

  /// The day the coach opened, or null before he opened any, which shows the
  /// week's first day.
  final int? openDay;

  /// He closed the day that was open, so nothing is unfolded.
  final bool closed;

  /// The day to unfold for a week whose first day is [first].
  int openDayFor(int first) => closed ? -1 : (openDay ?? first);

  ProgramWeekState copyWith({int? week, int? openDay, bool? closed}) =>
      ProgramWeekState(
        week: week ?? this.week,
        openDay: openDay ?? this.openDay,
        closed: closed ?? this.closed,
      );
}

/// The programme's week strip: which week is showing and which day is open.
class ProgramWeekCubit extends Cubit<ProgramWeekState> {
  ProgramWeekCubit() : super(const ProgramWeekState());

  bool canGoBack() => state.week > 1;

  bool canGoOn(int weeks) => state.week < weeks;

  void back() {
    if (!canGoBack()) return;
    emit(state.copyWith(week: state.week - 1));
  }

  void on(int weeks) {
    if (!canGoOn(weeks)) return;
    emit(state.copyWith(week: state.week + 1));
  }

  /// A day tapped opens, and the one already open closes. The choice stays with
  /// him when he moves to another week, the same day of it.
  void toggleDay(int dayOfWeek, {required int openDay}) {
    final open = openDay == dayOfWeek;
    emit(open
        ? state.copyWith(closed: true)
        : state.copyWith(openDay: dayOfWeek, closed: false));
  }
}

/// How the list of programmes is sorted and filtered.
/// Which of the three chips on the programmes list is picked.
enum ProgramListFilter { all, active, expired }

class ProgramListState {
  const ProgramListState({this.newestFirst = true, this.query = '', this.filter = ProgramListFilter.all});

  final bool newestFirst;
  final String query;

  /// Which of the three chips is picked.
  final ProgramListFilter filter;

  ProgramListState copyWith({bool? newestFirst, String? query, ProgramListFilter? filter}) =>
      ProgramListState(
        newestFirst: newestFirst ?? this.newestFirst,
        query: query ?? this.query,
        filter: filter ?? this.filter,
      );
}

class ProgramListCubit extends Cubit<ProgramListState> {
  ProgramListCubit() : super(const ProgramListState());

  void sortNewest(bool newest) => emit(state.copyWith(newestFirst: newest));

  void search(String query) => emit(state.copyWith(query: query));

  void clearSearch() => emit(state.copyWith(query: ''));

  void pickFilter(ProgramListFilter filter) => emit(state.copyWith(filter: filter));
}
