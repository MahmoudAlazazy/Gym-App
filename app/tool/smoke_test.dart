// End-to-end smoke test against a live Supabase project.
//
// Run it the moment the project URL and anon key exist:
//
//   cd app
//   dart run tool/smoke_test.dart --url=https://<ref>.supabase.co --anon=<anon key>
//
// Optional flags:
//   --keep        leave the created rows in the project instead of cleaning up
//   --coach=...   demo coach email      (default coach1@demo.local)
//   --client=...  demo client email     (default client@demo.local)
//   --password=...demo account password (required; nothing is stored here)
//
// It walks the same path the app walks: read the catalogue, sign in as the demo
// coach, build a workout with exercises, build a program with a day, assign the
// workout to the demo client, sign in as that client, log a set, mark the
// exercise done, read the program back, then delete everything it created.
//
// Every step prints PASS or, on failure, the step it stopped at plus the
// provider's own error text (Postgres error code, message, details, hint), and
// the script exits non-zero. It needs the schema and the seed to have run.
import 'dart:io';

import 'package:supabase/supabase.dart';

const _demoCoachId = '11111111-1111-1111-1111-111111111101';
const _demoClientId = '22222222-2222-2222-2222-222222222201';
const _expectedCatalogueRows = 1322;

class _Failure implements Exception {
  _Failure(this.step, this.detail);
  final String step;
  final String detail;
}

Future<void> main(List<String> args) async {
  final flags = <String, String>{};
  for (final a in args) {
    if (!a.startsWith('--')) continue;
    final eq = a.indexOf('=');
    if (eq == -1) {
      flags[a.substring(2)] = 'true';
    } else {
      flags[a.substring(2, eq)] = a.substring(eq + 1);
    }
  }

  final url =
      (flags['url'] ?? Platform.environment['SUPABASE_URL'] ?? '').trim();
  final anon =
      (flags['anon'] ?? Platform.environment['SUPABASE_ANON_KEY'] ?? '').trim();
  final coachEmail = flags['coach'] ?? 'coach1@demo.local';
  final clientEmail = flags['client'] ?? 'client@demo.local';
  final password =
      flags['password'] ?? Platform.environment['DEMO_PASSWORD'] ?? '';
  if (password.isEmpty) {
    stderr.writeln(
        'usage: dart run tool/smoke_test.dart --url=... --anon=... --password=...');
    exit(2);
  }
  final keep = flags.containsKey('keep');

  if (url.isEmpty || anon.isEmpty) {
    stderr.writeln('Missing credentials. Run:\n'
        '  dart run tool/smoke_test.dart --url=https://<ref>.supabase.co --anon=<anon key>\n'
        '(or export SUPABASE_URL and SUPABASE_ANON_KEY)');
    exit(2);
  }
  if (!url.startsWith('https://') && !url.startsWith('http://')) {
    stderr.writeln('--url must start with https:// (got "$url")');
    exit(2);
  }

  final client = SupabaseClient(url, anon);
  final created = <String, String>{}; // what cleanup has to remove
  final stamp = DateTime.now().millisecondsSinceEpoch;
  var stepNo = 0;

  Future<T> step<T>(String name, Future<T> Function() body) async {
    stepNo++;
    try {
      final value = await body();
      stdout.writeln('PASS $stepNo  $name');
      return value;
    } catch (e) {
      throw _Failure('$stepNo ($name)', _describe(e));
    }
  }

  try {
    // 1. The key reaches the project at all. The catalogue is readable by
    //    signed-in users only, so the anon role is refused: a Postgres 42501
    //    here still proves the request reached the database with a valid key.
    await step('the key reaches the project', () async {
      try {
        final res =
            await client.from('exercise_catalogue').select('id').limit(5);
        stdout
            .writeln('     note: anon could read ${res.length} catalogue rows; '
                'the policy says signed-in only');
        return res.length;
      } on PostgrestException catch (e) {
        if (e.code == '42501') {
          stdout.writeln('     note: anon is refused (42501) as intended, '
              'which means the key is valid and reached the database');
          return 0;
        }
        rethrow;
      }
    });

    // 2. Demo coach signs in.
    await step('sign in as $coachEmail', () async {
      final res = await client.auth
          .signInWithPassword(email: coachEmail, password: password);
      final id = res.user?.id;
      if (id != _demoCoachId) {
        throw 'signed in as $id, expected the seeded demo coach $_demoCoachId';
      }
      return id;
    });

    // 3. Catalogue is seeded and readable by a signed-in user.
    await step('read the exercise catalogue as the coach', () async {
      final res = await client
          .from('exercise_catalogue')
          .select('id')
          .count(CountOption.exact);
      final n = res.count;
      if (n != _expectedCatalogueRows) {
        throw 'catalogue has $n rows, expected $_expectedCatalogueRows '
            '(run the seed parts)';
      }
      return n;
    });

    // 4. Coach creates a workout.
    await step('create a workout', () async {
      final row = await client
          .from('workouts')
          .insert({
            'coach_id': _demoCoachId,
            'title': 'Smoke test push $stamp',
            'description':
                'Created by tool/smoke_test.dart, deleted at the end.',
            'level': 'intermediate',
            'duration_minutes': 45,
            'is_template': true,
          })
          .select('id')
          .single();
      created['workout'] = row['id'] as String;
      return row['id'];
    });

    // 5. Two exercises on that workout.
    final exerciseIds =
        await step('add two exercises to the workout', () async {
      final rows = await client.from('workout_exercises').insert([
        {
          'workout_id': created['workout'],
          'name': 'Bench Press',
          'sets': 3,
          'reps': '8',
          'rest_seconds': 120,
          'target_muscle': 'Chest',
          'position_index': 1,
        },
        {
          'workout_id': created['workout'],
          'name': 'Cable Fly',
          'sets': 3,
          'reps': '12',
          'rest_seconds': 60,
          'target_muscle': 'Chest',
          'position_index': 2,
        },
      ]).select('id');
      final ids = rows.map((r) => r['id'] as String).toList();
      if (ids.length != 2) throw 'expected 2 rows back, got ${ids.length}';
      created['exercise'] = ids.first;
      return ids;
    });

    // 6. Coach creates a program.
    await step('create a program', () async {
      final row = await client
          .from('training_programs')
          .insert({
            'coach_id': _demoCoachId,
            'title': 'Smoke test program $stamp',
            'goal': 'build_muscle',
            'weeks': 4,
            'notes': 'Created by tool/smoke_test.dart, deleted at the end.',
          })
          .select('id')
          .single();
      created['program'] = row['id'] as String;
      return row['id'];
    });

    // 7. A day in that program, pointing at the workout.
    await step('add a day to the program', () async {
      final row = await client
          .from('program_days')
          .insert({
            'program_id': created['program'],
            'week_index': 1,
            'day_of_week': 1,
            'workout_id': created['workout'],
            'label': 'Push',
          })
          .select('id')
          .single();
      created['program_day'] = row['id'] as String;
      return row['id'];
    });

    // 8. Assign the workout to the demo client. The policy requires the client
    //    to be subscribed to this coach, which 05-seed sets up.
    await step('assign the workout to the demo client', () async {
      final row = await client
          .from('workout_assignments')
          .insert({
            'workout_id': created['workout'],
            'client_id': _demoClientId,
            'coach_id': _demoCoachId,
            'scheduled_for': '2099-01-01',
            'status': 'scheduled',
          })
          .select('id')
          .single();
      created['assignment'] = row['id'] as String;
      return row['id'];
    });

    // 9. Demo client signs in.
    await step('sign in as $clientEmail', () async {
      final res = await client.auth
          .signInWithPassword(email: clientEmail, password: password);
      final id = res.user?.id;
      if (id != _demoClientId) {
        throw 'signed in as $id, expected the seeded demo client $_demoClientId';
      }
      return id;
    });

    // 10. Client sees his assignment.
    await step('the client sees his assignment', () async {
      final rows = await client
          .from('workout_assignments')
          .select('id, workout_id, status')
          .eq('id', created['assignment']!);
      if (rows.length != 1) throw 'assignment not visible to the client';
      return rows.length;
    });

    // 11. Client logs a set.
    await step('log a set with a weight', () async {
      final row = await client
          .from('workout_logs')
          .insert({
            'assignment_id': created['assignment'],
            'exercise_id': exerciseIds.first,
            'client_id': _demoClientId,
            'set_number': 1,
            'reps': 8,
            'weight_kg': 60,
            'rpe': 8,
            'skipped': false,
          })
          .select('id, weight_kg')
          .single();
      created['log'] = row['id'] as String;
      final w = double.tryParse('${row['weight_kg']}');
      if (w != 60) {
        throw 'weight came back as ${row['weight_kg']}, expected 60';
      }
      return row['id'];
    });

    // 12. Client marks the exercise done.
    await step('mark the exercise done', () async {
      final row = await client
          .from('workout_exercise_status')
          .insert({
            'assignment_id': created['assignment'],
            'workout_exercise_id': exerciseIds.first,
            'client_id': _demoClientId,
            'status': 'done',
          })
          .select('id')
          .single();
      created['status'] = row['id'] as String;
      return row['id'];
    });

    // 13. Client reads the program behind his assignment.
    await step('the client reads the program', () async {
      final rows = await client
          .from('training_programs')
          .select('id, title, weeks')
          .eq('id', created['program']!);
      if (rows.length != 1) {
        throw 'the client cannot read the program assigned to him '
            '(training_programs has no client select policy)';
      }
      return rows.length;
    });

    // 14. Cleanup, in dependency order, as the coach who owns the rows.
    if (keep) {
      stdout.writeln(
          'KEPT (--keep): ${created.entries.map((e) => '${e.key}=${e.value}').join(', ')}');
    } else {
      await step('sign back in as the coach to clean up', () async {
        final res = await client.auth
            .signInWithPassword(email: coachEmail, password: password);
        return res.user?.id;
      });

      await step('delete the program and its days', () async {
        await client
            .from('program_days')
            .delete()
            .eq('program_id', created['program']!);
        await client
            .from('training_programs')
            .delete()
            .eq('id', created['program']!);
        final left = await client
            .from('training_programs')
            .select('id')
            .eq('id', created['program']!);
        if (left.isNotEmpty) throw 'program still there after delete';
        return true;
      });

      // One delete: logs and statuses go with the assignment through the
      // foreign keys (on delete cascade), which is the same path the app takes.
      await step('delete the assignment and check its children went with it',
          () async {
        await client
            .from('workout_assignments')
            .delete()
            .eq('id', created['assignment']!);
        final left = await client
            .from('workout_assignments')
            .select('id')
            .eq('id', created['assignment']!);
        if (left.isNotEmpty) throw 'assignment still there after delete';
        final logs = await client
            .from('workout_logs')
            .select('id')
            .eq('assignment_id', created['assignment']!);
        if (logs.isNotEmpty) {
          throw '${logs.length} log rows survived the assignment delete';
        }
        final statuses = await client
            .from('workout_exercise_status')
            .select('id')
            .eq('assignment_id', created['assignment']!);
        if (statuses.isNotEmpty) {
          throw '${statuses.length} status rows survived the assignment delete';
        }
        return true;
      });

      await step('delete the workout and its exercises', () async {
        await client
            .from('workout_exercises')
            .delete()
            .eq('workout_id', created['workout']!);
        await client.from('workouts').delete().eq('id', created['workout']!);
        final left = await client
            .from('workouts')
            .select('id')
            .eq('id', created['workout']!);
        if (left.isNotEmpty) throw 'workout still there after delete';
        return true;
      });
    }

    stdout.writeln('\nALL $stepNo STEPS PASSED against $url');
    await client.auth.signOut();
    exit(0);
  } on _Failure catch (f) {
    stderr.writeln('\nFAILED at step ${f.step}');
    stderr.writeln(f.detail);
    if (created.isNotEmpty) {
      stderr.writeln('\nCreated before the failure (clean these up by hand, or '
          're-run once the cause is fixed): '
          '${created.entries.map((e) => '${e.key}=${e.value}').join(', ')}');
    }
    exit(1);
  } catch (e) {
    stderr.writeln('\nFAILED at step $stepNo with an unexpected error');
    stderr.writeln(_describe(e));
    exit(1);
  }
}

/// The provider's own words, not a generic failure.
String _describe(Object e) {
  if (e is PostgrestException) {
    final b = StringBuffer()
      ..writeln('  postgrest code: ${e.code ?? "(none)"}')
      ..writeln('  message: ${e.message}');
    if (e.details != null) b.writeln('  details: ${e.details}');
    if (e.hint != null) b.writeln('  hint: ${e.hint}');
    if (e.code == '42501') {
      b.writeln('  note: 42501 is row level security or a missing grant.');
    }
    if (e.code == '42P01') {
      b.writeln(
          '  note: 42P01 means the table does not exist: schema.sql did not run.');
    }
    if (e.code == '23503') {
      b.writeln(
          '  note: 23503 is a foreign key: the demo users or their profile '
          'rows are missing (05-seed).');
    }
    return b.toString().trimRight();
  }
  if (e is AuthException) {
    return '  auth status: ${e.statusCode ?? "(none)"}\n'
        '  message: ${e.message}\n'
        '  note: check the demo user exists and that --password is its password.';
  }
  if (e is SocketException || e is HttpException) {
    return '  network: $e\n'
        '  note: the URL is wrong, or the project is paused.';
  }
  return '  $e';
}
