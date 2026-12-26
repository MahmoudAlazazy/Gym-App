import 'package:flutter_bloc/flutter_bloc.dart';

/// Which of the two lists the programs screen is showing.
class ProgramsTabState {
  const ProgramsTabState({this.index = 0});

  /// 0 the programmes, 1 the sessions.
  final int index;

  ProgramsTabState copyWith({int? index}) => ProgramsTabState(index: index ?? this.index);
}

class ProgramsTabCubit extends Cubit<ProgramsTabState> {
  ProgramsTabCubit({int initialIndex = 0}) : super(ProgramsTabState(index: initialIndex));

  void showPrograms() => emit(state.copyWith(index: 0));

  void showSessions() => emit(state.copyWith(index: 1));
}
