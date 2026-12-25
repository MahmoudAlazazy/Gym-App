import 'package:flutter_bloc/flutter_bloc.dart';

/// Which month the frosted calendar is showing, and which day is picked in it.
class FrostedDateState {
  const FrostedDateState({required this.selected, required this.month});

  final DateTime selected;
  final DateTime month;

  FrostedDateState copyWith({DateTime? selected, DateTime? month}) =>
      FrostedDateState(
        selected: selected ?? this.selected,
        month: month ?? this.month,
      );
}

class FrostedDateCubit extends Cubit<FrostedDateState> {
  FrostedDateCubit(DateTime initial)
      : super(FrostedDateState(
          selected: DateTime(initial.year, initial.month, initial.day),
          month: DateTime(initial.year, initial.month),
        ));

  void shift(int months) =>
      emit(state.copyWith(month: DateTime(state.month.year, state.month.month + months)));

  void select(DateTime date) => emit(state.copyWith(selected: date));
}

/// What the coach typed into the country sheet's search.
class CountrySearchState {
  const CountrySearchState({this.query = ''});

  final String query;

  /// The query as it is matched: trimmed, lower case.
  String get needle => query.trim().toLowerCase();

  CountrySearchState copyWith({String? query}) =>
      CountrySearchState(query: query ?? this.query);
}

class CountrySearchCubit extends Cubit<CountrySearchState> {
  CountrySearchCubit() : super(const CountrySearchState());

  void search(String query) => emit(state.copyWith(query: query));
}
