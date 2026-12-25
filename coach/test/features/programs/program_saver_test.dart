import 'package:fit_club_coach/features/catalogue/domain/catalogue_exercise.dart';
import 'package:fit_club_coach/features/programs/data/programs_repository.dart';
import 'package:fit_club_coach/features/programs/domain/program_draft.dart';
import 'package:fit_club_coach/features/programs/domain/program_saver.dart';
import 'package:fit_club_coach/features/programs/domain/training_program.dart';
import 'package:fit_club_coach/features/sessions/data/sessions_repository.dart';
import 'package:fit_club_coach/features/sessions/domain/booked_session.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:flutter_test/flutter_test.dart';

/// A programmes repository that records the calls a save makes.
class _FakePrograms implements ProgramsRepository {
  final List<String> calls = [];
  bool failCreate = false;
  bool failDays = false;

  @override
  Future<String> createProgram({
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  }) async {
    calls.add('create:$title:$weeks');
    if (failCreate) throw StateError('refused');
    return 'p1';
  }

  @override
  Future<void> saveDays(String programId, List<ProgramDay> days) async {
    calls.add('days:${days.map((d) => '${d.dayOfWeek}->${d.workoutId}').join(',')}');
    if (failDays) throw StateError('refused');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSessions implements SessionsRepository {
  final List<String> titles = [];
  int calls = 0;
  int failOn = -1;

  @override
  Future<String> saveSession({
    String? id,
    required String title,
    String? description,
    required String level,
    int? durationMinutes,
    required List<SessionExercise> exercises,
  }) async {
    final index = calls++;
    titles.add(title);
    if (index == failOn) throw StateError('refused');
    return 'w$index';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CatalogueExercise _exercise(String id) => CatalogueExercise(
      id: id,
      name: 'Squat $id',
      targetMuscle: 'legs',
      mediaPath: '',
    );

void main() {
  group('what a complete programme is', () {
    test('a name shorter than two letters is refused first', () {
      final draft = ProgramDraft(title: 'A');
      expect(draft.problem, ProgramDraftProblem.needsName);
    });

    test('a named programme with no exercise is refused next', () {
      final draft = ProgramDraft(title: 'Push pull');
      expect(draft.problem, ProgramDraftProblem.needsExercise);
    });

    test('a day that was opened and left empty is not a training day', () {
      final draft = ProgramDraft(title: 'Push pull');
      draft.addExercises(1, [_exercise('squat')]);

      expect(draft.problem, isNull);
      expect(draft.filledDays.map((d) => d.$1), [1]);
      expect(draft.addedDayCount, 1);
    });

    test('the same movement is not added to a day twice', () {
      final draft = ProgramDraft(title: 'Push pull');
      draft.addExercises(0, [_exercise('squat'), _exercise('squat'), _exercise('bench')]);

      expect(draft.days.first.exercises, hasLength(2));
    });

    test('shrinking the week drops the days at its end', () {
      final draft = ProgramDraft(title: 'Push pull');
      draft.addExercises(2, [_exercise('squat')]);
      draft.setDayCount(2);

      expect(draft.days, hasLength(2));
      expect(draft.problem, ProgramDraftProblem.needsExercise);
    });
  });

  group('the order a programme is stored in', () {
    test('the programme, then one session per day, then the grid', () async {
      final programs = _FakePrograms();
      final sessions = _FakeSessions();
      final draft = ProgramDraft(title: 'Push pull', weeks: 6)
        ..addExercises(0, [_exercise('squat')])
        ..addExercises(2, [_exercise('bench')]);

      final outcome = await ProgramSaver(programs: programs, sessions: sessions)
          .save(draft, dayLabel: (index) => 'Day ${index + 1}');

      expect(outcome.result, ProgramSaveResult.saved);
      expect(programs.calls, ['create:Push pull:6', 'days:1->w0,3->w1']);
      expect(sessions.titles, ['Push pull · Day 1', 'Push pull · Day 3']);
    });

    test('a refused programme stores nothing and says nothing was stored', () async {
      final programs = _FakePrograms()..failCreate = true;
      final sessions = _FakeSessions();
      final draft = ProgramDraft(title: 'Push pull')..addExercises(0, [_exercise('squat')]);

      final outcome = await ProgramSaver(programs: programs, sessions: sessions)
          .save(draft, dayLabel: (index) => 'Day ${index + 1}');

      expect(outcome.result, ProgramSaveResult.notStarted);
      expect(outcome.error, isA<StateError>());
      expect(sessions.calls, 0);
      expect(programs.calls, ['create:Push pull:4']);
    });

    test('a day that fails leaves the programme saved and says so', () async {
      final programs = _FakePrograms();
      final sessions = _FakeSessions()..failOn = 1;
      final draft = ProgramDraft(title: 'Push pull')
        ..addExercises(0, [_exercise('squat')])
        ..addExercises(1, [_exercise('bench')]);

      final outcome = await ProgramSaver(programs: programs, sessions: sessions)
          .save(draft, dayLabel: (index) => 'Day ${index + 1}');

      expect(outcome.result, ProgramSaveResult.partlySaved);
      expect(programs.calls, ['create:Push pull:4'], reason: 'the grid is never written');
    });

    test('a named day is used in the session title, not the number', () async {
      final programs = _FakePrograms();
      final sessions = _FakeSessions();
      final draft = ProgramDraft(title: 'Push pull')..days.first.name = 'Legs';
      draft.addExercises(0, [_exercise('squat')]);

      await ProgramSaver(programs: programs, sessions: sessions)
          .save(draft, dayLabel: (index) => 'Day ${index + 1}');

      expect(sessions.titles, ['Push pull · Legs']);
    });
  });
}
