import 'package:fit_club_coach/features/programs/domain/program_saver.dart';
import 'package:fit_club_coach/features/programs/presentation/new_program_cubit.dart';
import 'package:fit_club_coach/features/programs/data/programs_repository.dart';
import 'package:fit_club_coach/features/programs/domain/training_program.dart';
import 'package:fit_club_coach/features/catalogue/domain/catalogue_exercise.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:fit_club_coach/features/sessions/data/sessions_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// The programme being written, without the screen: what a stepper does to the
/// draft, what a save refuses, and what it says when the server refuses first.
class _Programs implements ProgramsRepository {
  _Programs({this.failCreate = false, this.failGrid = false});

  final bool failCreate;
  final bool failGrid;
  final List<TrainingProgram> created = [];
  int grids = 0;

  final List<String> titles = [];

  @override
  Future<String> createProgram({
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  }) async {
    if (failCreate) throw StateError('no program');
    titles.add(title);
    return 'p-1';
  }

  @override
  Future<void> saveDays(String programId, List<ProgramDay> days) async {
    grids++;
    if (failGrid) throw StateError('no grid');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sessions implements SessionsRepository {
  final List<String> created = [];

  @override
  Future<String> saveSession({
    String? id,
    required String title,
    String? description,
    required String level,
    int? durationMinutes,
    required List<SessionExercise> exercises,
  }) async {
    created.add(title);
    return 's-${created.length}';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Programs programs;
  late _Sessions sessions;
  late ProgramSaver saver;
  late NewProgramCubit cubit;

  setUp(() {
    programs = _Programs();
    sessions = _Sessions();
    saver = ProgramSaver(programs: programs, sessions: sessions);
    cubit = NewProgramCubit();
  });

  test('a stepper moves the draft, and stays inside its limits', () {
    expect(cubit.draft.weeks, 4);
    cubit.setWeeks(5);
    expect(cubit.draft.weeks, 5);
    cubit.setWeeks(0);
    expect(cubit.draft.weeks, 5);
    cubit.setWeeks(53);
    expect(cubit.draft.weeks, 5);

    expect(cubit.draft.days, hasLength(3));
    cubit.setDayCount(5);
    expect(cubit.draft.days, hasLength(5));
    cubit.setDayCount(2);
    expect(cubit.draft.days, hasLength(2));
  });

  test('a programme with no name is refused before anything is written', () async {
    final result = await cubit.save(
        saver: saver, title: '  ', notes: '', dayLabel: (i) => 'Day ${i + 1}');
    expect(result, ProgramSaveResult.notStarted);
    expect(cubit.state.problem, NewProgramProblem.needsName);
    expect(programs.titles, isEmpty);
  });

  test('a programme with no exercise on any day is refused too', () async {
    final result = await cubit.save(
        saver: saver, title: 'Strength', notes: '', dayLabel: (i) => 'Day ${i + 1}');
    expect(result, ProgramSaveResult.notStarted);
    expect(cubit.state.problem, NewProgramProblem.needsExercise);
  });

  test('a complete programme is written in the order the data needs', () async {
    cubit.setDayCount(1);
    cubit.addExercises(0, [const CatalogueExercise(id: 'e-1', name: 'Squat')]);
    final result = await cubit.save(
        saver: saver, title: 'Strength', notes: 'week one', dayLabel: (i) => 'Day ${i + 1}');
    expect(result, ProgramSaveResult.saved);
    expect(cubit.state.problem, isNull);
    expect(programs.titles.single, 'Strength');
    expect(sessions.created, hasLength(1));
    expect(sessions.created.single, contains('Day 1'));
  });

  test('a save the server refuses is named, and the draft survives', () async {
    programs = _Programs(failCreate: true);
    saver = ProgramSaver(programs: programs, sessions: sessions);
    cubit.setDayCount(1);
    cubit.addExercises(0, [const CatalogueExercise(id: 'e-1', name: 'Squat')]);
    final result = await cubit.save(
        saver: saver, title: 'Strength', notes: '', dayLabel: (i) => 'Day ${i + 1}');
    expect(result, ProgramSaveResult.notStarted);
    expect(cubit.state.problem, NewProgramProblem.saveFailed);
    expect(cubit.state.error, isNotNull);
    expect(cubit.state.saving, isFalse);
    expect(cubit.draft.days.first.exercises, hasLength(1));
  });
}
