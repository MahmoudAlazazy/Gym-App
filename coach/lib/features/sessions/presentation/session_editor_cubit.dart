import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/coach_session.dart';

/// The one thing the editor needs from the sessions cubit: to write a session.
/// It is an interface so a test can stand in for the repository and the network.
abstract interface class SessionSaver {
  Future<String?> save({
    String? id,
    required String title,
    required String level,
    required List<SessionExercise> exercises,
    String? description,
    int? durationMinutes,
  });
}

/// What the editor refuses, in the screen's words.
enum SessionEditorProblem { needsTitle, needsExercise, saveFailed }

/// The session being written: its level, its exercises, and whether it is on its
/// way to the server.
class SessionEditorState {
  const SessionEditorState({
    this.level = 'intermediate',
    this.exercises = const [],
    this.saving = false,
    this.problem,
  });

  final String level;
  final List<SessionExercise> exercises;
  final bool saving;
  final SessionEditorProblem? problem;

  SessionEditorState copyWith({
    String? level,
    List<SessionExercise>? exercises,
    bool? saving,
    SessionEditorProblem? problem,
    bool clearProblem = false,
  }) =>
      SessionEditorState(
        level: level ?? this.level,
        exercises: exercises ?? this.exercises,
        saving: saving ?? this.saving,
        problem: clearProblem ? null : (problem ?? this.problem),
      );
}

/// The rules of a session: it needs a title and at least one exercise before it
/// can be written, and the list of exercises is the thing being edited.
///
/// The text fields stay with the screen, which owns what is being typed; what is
/// stored and sent lives here.
class SessionEditorCubit extends Cubit<SessionEditorState> {
  SessionEditorCubit({CoachSession? existing})
      : super(SessionEditorState(
          level: existing?.level ?? 'intermediate',
          exercises: [...?existing?.exercises],
        ));

  List<SessionExercise> get exercises => state.exercises;

  void setLevel(String level) {
    if (level == state.level) return;
    emit(state.copyWith(level: level, clearProblem: true));
  }

  /// A new exercise goes on the end; an edited one takes its own place back.
  void putExercise(SessionExercise exercise, {int? index}) {
    final list = [...state.exercises];
    if (index == null) {
      list.add(exercise);
    } else {
      list[index] = exercise;
    }
    emit(state.copyWith(exercises: list, clearProblem: true));
  }

  void removeExercise(int index) {
    final list = [...state.exercises];
    list.removeAt(index);
    emit(state.copyWith(exercises: list));
  }

  /// Writes the session through the cubit that owns the repository. Returns the
  /// saved id, or null when nothing was written; the reason is in the state.
  Future<String?> save({
    required SessionSaver saver,
    String? id,
    required String title,
    required String description,
    int? durationMinutes,
  }) async {
    if (state.saving) return null;
    if (title.trim().isEmpty) {
      emit(state.copyWith(problem: SessionEditorProblem.needsTitle));
      return null;
    }
    if (state.exercises.isEmpty) {
      emit(state.copyWith(problem: SessionEditorProblem.needsExercise));
      return null;
    }
    emit(state.copyWith(saving: true, clearProblem: true));
    final savedId = await saver.save(
      id: id,
      title: title.trim(),
      description: description.trim(),
      level: state.level,
      durationMinutes: durationMinutes,
      exercises: state.exercises,
    );
    if (savedId == null) {
      emit(state.copyWith(saving: false, problem: SessionEditorProblem.saveFailed));
      return null;
    }
    emit(state.copyWith(saving: false));
    return savedId;
  }
}
