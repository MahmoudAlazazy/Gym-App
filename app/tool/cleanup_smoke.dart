// Removes everything the smoke test ever created in the demo project.
//
//   dart run tool/cleanup_smoke.dart --url=... --anon=...
//
// Matches only rows whose title starts with "Smoke test", which is what
// tool/smoke_test.dart always uses. Nothing else in the project is touched.
import 'dart:io';
import 'package:supabase/supabase.dart';

Future<void> main(List<String> args) async {
  final flags = <String, String>{};
  for (final a in args) {
    if (!a.startsWith('--')) continue;
    final eq = a.indexOf('=');
    if (eq > 0) flags[a.substring(2, eq)] = a.substring(eq + 1);
  }
  final url =
      (flags['url'] ?? Platform.environment['SUPABASE_URL'] ?? '').trim();
  final anon =
      (flags['anon'] ?? Platform.environment['SUPABASE_ANON_KEY'] ?? '').trim();
  final password =
      (flags['password'] ?? Platform.environment['DEMO_PASSWORD'] ?? '').trim();
  if (password.isEmpty) {
    stderr.writeln(
        'usage: dart run tool/cleanup_smoke.dart --url=... --anon=... --password=...');
    exit(2);
  }
  if (url.isEmpty || anon.isEmpty) {
    stderr.writeln(
        'usage: dart run tool/cleanup_smoke.dart --url=... --anon=...');
    exit(2);
  }

  final client = SupabaseClient(url, anon);
  await client.auth
      .signInWithPassword(email: 'coach1@demo.local', password: password);

  final workouts = await client
      .from('workouts')
      .select('id, title')
      .ilike('title', 'Smoke test%');
  final programs = await client
      .from('training_programs')
      .select('id, title')
      .ilike('title', 'Smoke test%');

  stdout.writeln('found ${workouts.length} workouts and ${programs.length} '
      'programs titled "Smoke test..."');

  var assignmentsDeleted = 0;
  var logsBefore = 0;
  var statusesBefore = 0;

  for (final p in programs) {
    final id = p['id'] as String;
    await client.from('program_days').delete().eq('program_id', id);
    await client.from('training_programs').delete().eq('id', id);
  }

  for (final w in workouts) {
    final id = w['id'] as String;
    final assignments = await client
        .from('workout_assignments')
        .select('id')
        .eq('workout_id', id);
    for (final a in assignments) {
      final aid = a['id'] as String;
      final logs = await client
          .from('workout_logs')
          .select('id')
          .eq('assignment_id', aid);
      final statuses = await client
          .from('workout_exercise_status')
          .select('id')
          .eq('assignment_id', aid);
      logsBefore += logs.length;
      statusesBefore += statuses.length;
      await client.from('workout_assignments').delete().eq('id', aid);
      assignmentsDeleted++;
    }
    await client.from('workout_exercises').delete().eq('workout_id', id);
    await client.from('workouts').delete().eq('id', id);
  }

  // Confirm: nothing matching the prefix is left anywhere.
  final leftWorkouts =
      await client.from('workouts').select('id').ilike('title', 'Smoke test%');
  final leftPrograms = await client
      .from('training_programs')
      .select('id')
      .ilike('title', 'Smoke test%');
  final leftAssignments = await client
      .from('workout_assignments')
      .select('id')
      .inFilter(
          'workout_id',
          workouts.map((w) => w['id'] as String).toList().isEmpty
              ? ['00000000-0000-0000-0000-000000000000']
              : workouts.map((w) => w['id'] as String).toList());

  stdout.writeln(
      'deleted: ${workouts.length} workouts, ${programs.length} programs, '
      '$assignmentsDeleted assignments (with $logsBefore logs and '
      '$statusesBefore statuses)');
  stdout.writeln('left with the prefix: workouts=${leftWorkouts.length}, '
      'programs=${leftPrograms.length}, assignments=${leftAssignments.length}');

  await client.auth.signOut();
  exit(leftWorkouts.isEmpty && leftPrograms.isEmpty && leftAssignments.isEmpty
      ? 0
      : 1);
}
