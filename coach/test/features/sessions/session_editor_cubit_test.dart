import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:fit_club_coach/features/sessions/presentation/session_editor_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// The session being written, without the screen: what the level chips do, what
/// the exercise list keeps, and what the editor refuses to save.
class _Sessions implements SessionSaver {
  final List<List<SessionExercise>> saved = [];

  @override
  Future<String?> save({
    String? id,
    required String title,
    required String level,
    required List<SessionExercise> exercises,
    String? description,
    int? durationMinutes,
  }) async {
    saved.add(exercises);
    return 'session-1';
  }
}

SessionExercise _exercise(String name) =>
    SessionExercise(name: name, sets: 3, reps: '10', restSeconds: 60);

void main() {
  test('a new session starts at intermediate with nothing on it', () {
    final cubit = SessionEditorCubit();
    expect(cubit.state.level, 'intermediate');
    expect(cubit.state.exercises, isEmpty);
  });

  test('editing a session keeps its own level and exercises', () {
    final existing = CoachSession(
      id: 's-1',
      title: 'Push',
      level: 'advanced',
      exercises: [_exercise('Bench')],
    );
    final cubit = SessionEditorCubit(existing: existing);
    expect(cubit.state.level, 'advanced');
    expect(cubit.state.exercises.single.name, 'Bench');
  });

  test('a new exercise goes on the end, an edited one takes its place back', () {
    final cubit = SessionEditorCubit();
    cubit.putExercise(_exercise('Squat'));
    cubit.putExercise(_exercise('Bench'));
    expect(cubit.state.exercises.map((e) => e.name), ['Squat', 'Bench']);
    cubit.putExercise(_exercise('Deadlift'), index: 0);
    expect(cubit.state.exercises.map((e) => e.name), ['Deadlift', 'Bench']);
    cubit.removeExercise(0);
    expect(cubit.state.exercises.single.name, 'Bench');
  });

  test('a session with no title is refused before anything is written', () async {
    final saver = _Sessions();
    final cubit = SessionEditorCubit();
    cubit.putExercise(_exercise('Squat'));
    final id = await cubit.save(
        saver: saver, title: '   ', description: '', durationMinutes: 45);
    expect(id, isNull);
    expect(cubit.state.problem, SessionEditorProblem.needsTitle);
    expect(saver.saved, isEmpty);
  });

  test('a session with no exercise is refused too', () async {
    final saver = _Sessions();
    final cubit = SessionEditorCubit();
    final id = await cubit.save(
        saver: saver, title: 'Push', description: '', durationMinutes: 45);
    expect(id, isNull);
    expect(cubit.state.problem, SessionEditorProblem.needsExercise);
    expect(saver.saved, isEmpty);
  });

  test('a complete session is written with its own exercises', () async {
    final saver = _Sessions();
    final cubit = SessionEditorCubit();
    cubit.setLevel('beginner');
    cubit.putExercise(_exercise('Squat'));
    final id = await cubit.save(
        saver: saver, title: 'Push', description: '', durationMinutes: 45);
    expect(id, 'session-1');
    expect(saver.saved.single.single.name, 'Squat');
    expect(cubit.state.saving, isFalse);
  });
}
