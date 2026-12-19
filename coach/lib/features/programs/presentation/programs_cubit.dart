import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/programs_repository.dart';
import '../domain/training_program.dart';

/// The coach's programs as the list draws them.
class ProgramsState {
  const ProgramsState({
    this.programs = const [],
    this.busy = false,
    this.failure,
  });

  final List<TrainingProgram> programs;
  final bool busy;
  final Object? failure;
}

/// The programs list's state, and the two actions that change it.
class ProgramsCubit extends Cubit<ProgramsState> {
  ProgramsCubit(this._repo) : super(const ProgramsState());

  final ProgramsRepository _repo;

  List<TrainingProgram> get programs => state.programs;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get hasFailed => state.failure != null;

  Future<void> load() async {
    if (state.busy) return;
    emit(ProgramsState(programs: state.programs, busy: true));
    try {
      emit(ProgramsState(programs: await _repo.loadPrograms()));
    } catch (error) {
      emit(ProgramsState(programs: state.programs, failure: error));
    }
  }

  /// Removes the program from the list only after the server accepted it, so a
  /// row never disappears and comes back.
  Future<bool> delete(String id) async {
    if (state.busy) return false;
    emit(ProgramsState(programs: state.programs, busy: true));
    try {
      await _repo.deleteProgram(id);
      emit(ProgramsState(
          programs: state.programs.where((p) => p.id != id).toList()));
      return true;
    } catch (error) {
      emit(ProgramsState(programs: state.programs, failure: error));
      return false;
    }
  }
}
