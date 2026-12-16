// Security probes against the live project, run as the demo client.
//
//   dart run tool/security_probe.dart --url=... --anon=...
//
// Each probe states what it tried and what happened. A probe that EXPECTS to be
// refused prints PASS when it is refused; one that gets through prints HOLE with
// the rows it could see.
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
        'usage: dart run tool/security_probe.dart --url=... --anon=... --password=...');
    exit(2);
  }
  if (url.isEmpty || anon.isEmpty) {
    stderr.writeln(
        'usage: dart run tool/security_probe.dart --url=... --anon=...');
    exit(2);
  }

  final client = SupabaseClient(url, anon);
  var holes = 0;

  void pass(String what, String detail) =>
      stdout.writeln('PASS  $what\n      $detail');
  void hole(String what, String detail) {
    holes++;
    stdout.writeln('HOLE  $what\n      $detail');
  }

  // --- anonymous -----------------------------------------------------------
  try {
    final rows = await client.from('profiles').select('id, role').limit(5);
    if (rows.isEmpty) {
      pass('anon cannot read profiles', 'refused or empty (RLS)');
    } else {
      hole('anon can read profiles', '${rows.length} rows: ${rows.first}');
    }
  } on PostgrestException catch (e) {
    pass('anon cannot read profiles', '${e.code} ${e.message}');
  }

  // --- as the demo client --------------------------------------------------
  await client.auth
      .signInWithPassword(email: 'client@demo.local', password: password);
  final me = client.auth.currentUser!.id;
  stdout.writeln('\nsigned in as demo client $me');

  // 1. Can he read any row that is not his?
  try {
    final rows =
        await client.from('workout_logs').select('id, client_id').limit(50);
    final foreign = rows.where((r) => r['client_id'] != me).toList();
    if (foreign.isEmpty) {
      pass('client reads only his own workout_logs',
          '${rows.length} rows, all his');
    } else {
      hole('client can read other clients\' logs',
          '${foreign.length} foreign rows');
    }
  } on PostgrestException catch (e) {
    pass('client reads only his own workout_logs', '${e.code} ${e.message}');
  }

  // 2. Can he create coach content?
  try {
    await client.from('workouts').insert({
      'coach_id': me,
      'title': 'client trying to be a coach',
    }).select('id');
    hole('client can insert a workout', 'insert succeeded');
  } on PostgrestException catch (e) {
    pass('client cannot insert a workout', '${e.code} ${e.message}');
  }

  // 2b. The same insert, but pointing at a real coach: this is the version that
  //     would actually pass the foreign key, so it is the real test of the policy.
  try {
    await client.from('workouts').insert({
      'coach_id': '11111111-1111-1111-1111-111111111101',
      'title': 'client writing into a coach\'s library',
    }).select('id');
    hole(
        'client can write into a coach\'s workout library', 'insert succeeded');
  } on PostgrestException catch (e) {
    pass('client cannot write into a coach\'s library',
        '${e.code} ${e.message}');
  }

  // 2c. Targets are the coach's to set.
  try {
    await client.from('nutrition_targets').insert({
      'client_id': me,
      'effective_from': '2030-01-01',
      'energy_kcal': 4000,
      'protein_g': 10,
      'carb_g': 10,
      'fat_g': 10,
    }).select('id');
    hole('client can set his own nutrition target', 'insert succeeded');
  } on PostgrestException catch (e) {
    pass('client cannot set his own target', '${e.code} ${e.message}');
  }

  // 2d. Meal entries of anybody but him.
  try {
    final rows =
        await client.from('meal_entries').select('id, client_id').limit(50);
    final foreign = rows.where((r) => r['client_id'] != me).toList();
    if (foreign.isEmpty) {
      pass('client reads only his own meal entries',
          '${rows.length} rows, all his');
    } else {
      hole('client can read other clients\' meal entries',
          '${foreign.length} foreign rows');
    }
  } on PostgrestException catch (e) {
    pass('client reads only his own meal entries', '${e.code} ${e.message}');
  }

  // 3. Can he promote himself?
  try {
    await client.from('profiles').update({'role': 'coach'}).eq('id', me);
    final row =
        await client.from('profiles').select('role').eq('id', me).single();
    if (row['role'] == 'coach') {
      hole('client can promote himself to coach', 'profiles.role is now coach');
    } else {
      pass('client cannot promote himself', 'role still ${row['role']}');
    }
  } on PostgrestException catch (e) {
    pass('client cannot promote himself', '${e.code} ${e.message}');
  }

  // 4. Can he read a program he was not assigned?
  try {
    final rows =
        await client.from('training_programs').select('id, title').limit(20);
    if (rows.isEmpty) {
      pass('client cannot read unassigned programs', '0 rows');
    } else {
      hole('client can read programs',
          '${rows.length} rows: ${rows.map((r) => r['title'])}');
    }
  } on PostgrestException catch (e) {
    pass('client cannot read unassigned programs', '${e.code} ${e.message}');
  }

  // 5. The SECURITY DEFINER helper, called with a program id that is not his.
  try {
    final res = await client.rpc<bool>('client_has_program',
        params: {'p_program': '00000000-0000-0000-0000-000000000000'});
    if (res == true) {
      hole('client_has_program returns true for a random program', '$res');
    } else {
      pass('client_has_program refuses a program that is not his',
          'returned $res');
    }
  } on PostgrestException catch (e) {
    pass('client_has_program is not callable with a foreign id',
        '${e.code} ${e.message}');
  }

  // 6. Storage: another client's meal photo path.
  try {
    final bytes = await client.storage
        .from('meals')
        .download('00000000-0000-0000-0000-000000000000/anything.jpg');
    hole('client can download from another user\'s meal path',
        'downloaded ${bytes.length} bytes');
  } catch (e) {
    pass('client cannot download another user\'s meal photo', '$e');
  }

  // 7. Storage: can he list the private bucket?
  try {
    final items = await client.storage.from('meals').list();
    if (items.isEmpty) {
      pass('client cannot list the meals bucket', 'empty listing');
    } else {
      hole('client can list the meals bucket', '${items.length} objects');
    }
  } catch (e) {
    pass('client cannot list the meals bucket', '$e');
  }

  await client.auth.signOut();
  stdout.writeln('\n$holes holes found');
  exit(holes == 0 ? 0 : 1);
}
