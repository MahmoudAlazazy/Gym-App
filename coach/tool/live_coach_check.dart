// Runs the coach app's own repositories against the deployed API, from outside
// the app. Not part of the suite: it needs the network and a real account.
//
//   flutter test tool/live_coach_check.dart
//
// Every step prints PASS or FAIL with the reason, so a screen that would break
// on real data shows up here before it shows up on a phone.
import 'package:flutter_test/flutter_test.dart';
import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/auth/data/api_coach_repository.dart';
import 'package:fit_club_coach/features/chat/data/api_chat_repository.dart';
import 'package:fit_club_coach/features/clients/data/api_clients_repository.dart';
import 'package:fit_club_coach/features/home/data/api_home_source.dart';
import 'package:fit_club_coach/features/meals/data/api_meals_repository.dart';
import 'package:fit_club_coach/features/meals/domain/coach_meal.dart';
import 'package:fit_club_coach/features/programs/data/api_programs_repository.dart';
import 'package:fit_club_coach/features/programs/domain/training_program.dart';
import 'package:fit_club_coach/features/sessions/data/api_assignments_repository.dart';
import 'package:fit_club_coach/features/sessions/data/api_sessions_repository.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';

const _base = 'https://fitclub-api-9nnt.onrender.com';
const _email = 'demo.coach1@fitclub-demo.test';
const _password = 'Demo!2026';

int _passed = 0;
int _failed = 0;

Future<void> step(String name, Future<void> Function() run) async {
  try {
    await run();
    _passed++;
    // ignore: avoid_print
    print('PASS  $name');
  } catch (e) {
    _failed++;
    // ignore: avoid_print
    print('FAIL  $name  ->  $e');
  }
}

void main() {
  test('every coach repository against the live API', () async {
    final store = InMemoryTokenStore();
    final api = ApiClient(tokenStore: store, baseUrl: _base);
    final coach = ApiCoachRepository(api: api, tokens: store);
    final clients = ApiClientsRepository(api);
    final home = ApiHomeSource(api);
    final chat = ApiChatRepository(api);
    final meals = ApiMealsRepository(api);
    final programs = ApiProgramsRepository(api);
    final sessions = ApiSessionsRepository(api);
    final assignments = ApiAssignmentsRepository(api);

    var clientId = '';
    var programId = '';
    var sessionId = '';
    var mealId = '';

    await step('sign in', () async {
      final profile = await coach.signIn(email: _email, password: _password);
      // ignore: avoid_print
      print('      signed in as ${profile.fullName} application=${profile.application?.status}');
      expect(profile.fullName, isNotEmpty);
    });
    await step('loadSignedIn', () async {
      final profile = await coach.loadSignedIn();
      expect(profile, isNotNull);
    });
    await step('saveProfile (same values back)', () async {
      final profile = await coach.loadSignedIn();
      await coach.saveProfile(
        fullName: profile!.fullName,
        phone: profile.phone,
        headline: profile.headline,
        bio: profile.bio,
      );
    });
    await step('home snapshot', () async {
      final snap = await home.load();
      // ignore: avoid_print
      print('      active=${snap.activeClients} today=${snap.sessionsToday} '
          'unread=${snap.unreadMessages} meals=${snap.mealsInLibrary} '
          'formChecks=${snap.formChecksWaiting} next=${snap.next?.clientName}');
    });
    await step('clients list', () async {
      final list = await clients.loadClients();
      // ignore: avoid_print
      print('      ${list.length} clients: ${list.map((c) => c.name).join(', ')}');
      expect(list, isNotEmpty);
      clientId = list.first.id;
    });
    await step('client detail', () async {
      final detail = await clients.loadDetail(clientId);
      // ignore: avoid_print
      print('      detail: name=${detail.client.name} targets=${!detail.targets.isEmpty} '
          'upcoming=${detail.upcoming.length} recentDone=${detail.recentDone.length} '
          'meals=${detail.recentMeals.length}');
    });
    await step('conversations', () async {
      final list = await chat.loadConversations();
      // ignore: avoid_print
      print('      ${list.length} conversations');
    });
    await step('chat thread', () async {
      final list = await chat.loadThread(clientId);
      // ignore: avoid_print
      print('      ${list.length} messages with the first client');
    });
    await step('chat send', () async {
      await chat.send(clientId: clientId, body: 'Probe message from the coach app check.');
    });
    await step('chat markRead', () async {
      await chat.markRead(clientId);
    });
    await step('meals list', () async {
      final list = await meals.loadMeals();
      // ignore: avoid_print
      print('      ${list.length} meals');
    });
    await step('meal save + delete', () async {
      mealId = await meals.saveMeal(const CoachMealDraft(
        nameEn: 'Probe meal',
        kcal: 250,
      ));
      expect(mealId, isNotEmpty);
      await meals.deleteMeal(mealId);
    });
    await step('catalogue search', () async {
      final list = await meals.searchCatalogue('chicken');
      // ignore: avoid_print
      print('      ${list.length} catalogue rows for "chicken"');
    });
    await step('sessions (workout templates) list', () async {
      final list = await sessions.loadSessions();
      // ignore: avoid_print
      print('      ${list.length} sessions: ${list.map((s) => s.title).join(', ')}');
    });
    await step('session save + read + delete', () async {
      sessionId = await sessions.saveSession(
        id: null,
        title: 'Probe session',
        description: null,
        level: 'intermediate',
        durationMinutes: 30,
        exercises: const [
          SessionExercise(name: 'Probe squat', sets: 3, reps: '8', restSeconds: 60),
        ],
      );
      final one = await sessions.loadSession(sessionId);
      expect(one.title, 'Probe session');
      await sessions.deleteSession(sessionId);
    });
    await step('programs list', () async {
      final list = await programs.loadPrograms();
      // ignore: avoid_print
      print('      ${list.length} programmes');
    });
    await step('program create + saveDays twice + read + delete', () async {
      programId = await programs.createProgram(
        title: 'Probe programme',
        goal: 'probe',
        weeks: 2,
        notes: null,
      );
      final grid = [
        ProgramDay(weekIndex: 1, dayOfWeek: 1, workoutId: null, label: 'Probe day'),
        ProgramDay(weekIndex: 1, dayOfWeek: 3, workoutId: null, label: 'Probe day two'),
      ];
      await programs.saveDays(programId, grid);
      // The second save is the one that used to fail: the grid keeps a day
      // exactly where it already was.
      await programs.saveDays(programId, grid);
      final one = await programs.loadProgram(programId);
      expect(one.days.length, 2);
      await programs.updateProgram(id: programId, title: 'Probe programme edited', weeks: 2, goal: 'probe', notes: null);
      await programs.deleteProgram(programId);
    });
    await step('assignments today', () async {
      final list = await assignments.loadForDay(DateTime.now());
      // ignore: avoid_print
      print('      ${list.length} assignments today');
    });
    await step('assignments upcoming', () async {
      final list = await assignments.loadUpcoming();
      // ignore: avoid_print
      print('      ${list.length} upcoming assignments');
    });

    // ignore: avoid_print
    print('\n$_passed passed, $_failed failed');
    expect(_failed, 0);
  }, timeout: const Timeout(Duration(seconds: 300)));
}
