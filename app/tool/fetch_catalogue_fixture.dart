import 'dart:convert';
import 'dart:io';
import 'package:supabase/supabase.dart';

const _names = [
  'barbell squat',
  'lat pulldown',
  'bench press',
  'deadlift',
  'leg press',
  'plank',
  'pull up',
  'romanian deadlift',
  'seated cable row',
  'dumbbell shoulder press',
];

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
        'usage: dart run tool/fetch_catalogue_fixture.dart --url=... --anon=... --password=...');
    exit(2);
  }
  if (url.isEmpty || anon.isEmpty) {
    stderr.writeln('usage: dart run tool/fetch_catalogue_fixture.dart '
        '--url=... --anon=...');
    exit(2);
  }
  final client = SupabaseClient(url, anon);
  await client.auth
      .signInWithPassword(email: 'coach1@demo.local', password: password);

  final out = <Map<String, dynamic>>[];
  for (final n in _names) {
    final rows = await client
        .from('exercise_catalogue')
        .select(
            'id, name, body_part, equipment, target_muscle, secondary_muscles, '
            'category, instructions')
        .ilike('name', '%$n%')
        .limit(1);
    if (rows.isEmpty) {
      stdout.writeln('missing: $n');
      continue;
    }
    out.add(Map<String, dynamic>.from(rows.first as Map));
  }
  await client.auth.signOut();

  final file = File('test/fixtures/catalogue_live.json');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(out));
  for (final r in out) {
    stdout.writeln('${r['id']}  ${r['name']}  target=${r['target_muscle']}  '
        'secondary=${(r['secondary_muscles'] as List).join("/")}');
  }
  stdout.writeln('${out.length} rows -> ${file.path}');
  exit(0);
}
