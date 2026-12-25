import 'package:flutter_bloc/flutter_bloc.dart';

import '../../sessions/data/sessions_repository.dart';
import '../../sessions/domain/coach_session.dart';
import '../data/programs_repository.dart';
import '../domain/training_program.dart';

/// What the program editor can do: read the sessions a day can point at, and
/// write the program, its days and its weeks.
///
/// The screen used to reach into the scope for both repositories and run the
/// three writes itself. The order they go in is a rule, not a layout, so it lives
/// here where a fake repository can prove it.
class ProgramEditorCubit extends Cubit<bool> {
  ProgramEditorCubit({required ProgramsRepository programs, required SessionsRepository sessions})
      : _programs = programs,
        _sessions = sessions,
        super(false);

  final ProgramsRepository _programs;
  final SessionsRepository _sessions;

  /// True while a save is in flight, so the button can say so.
  bool get busy => state;

  Future<List<CoachSession>> loadSessions() async {
    try {
      return await _sessions.loadSessions();
    } catch (_) {
      // A session list that will not load leaves the picker empty; the program
      // itself can still be saved without pointing a day at a session.
      return const <CoachSession>[];
    }
  }

  /// Writes the program, then its day grid. A create or update that fails stops
  /// before the grid, so a failed save never leaves half a program behind; the
  /// caller gets the failure and says it.
  Future<({bool ok, Object? error})> save({
    required String? id,
    required String title,
    required int weeks,
    required String notes,
    required List<ProgramDay> days,
  }) async {
    if (state) return (ok: false, error: null);
    emit(true);
    try {
      final String programId;
      if (id == null) {
        programId = await _programs.createProgram(
          title: title,
          weeks: weeks,
          notes: notes.isEmpty ? null : notes,
        );
      } else {
        programId = id;
        await _programs.updateProgram(
          id: id,
          title: title,
          weeks: weeks,
          notes: notes.isEmpty ? null : notes,
        );
      }
      await _programs.saveDays(programId, days);
      emit(false);
      return (ok: true, error: null);
    } catch (error) {
      emit(false);
      return (ok: false, error: error);
    }
  }
}
