// Compares the live project's columns against supabase/schema.sql.
//
//   dart run tool/schema_probe.dart --url=... --anon=...
//
// Signs in as the demo coach (so PostgREST validates the columns instead of
// refusing on grants), then asks for every expected column, one table at a time.
// Prints the columns and tables that are missing, and exits 1 if any are.
import 'dart:io';

import 'package:supabase/supabase.dart';


const _coachEmail = 'coach1@demo.local';

Future<void> main(List<String> args) async {
  final flags = <String, String>{};
  for (final a in args) {
    if (!a.startsWith('--')) continue;
    final eq = a.indexOf('=');
    if (eq > 0) flags[a.substring(2, eq)] = a.substring(eq + 1);
  }
  final url = (flags['url'] ?? Platform.environment['SUPABASE_URL'] ?? '').trim();
  final anon =
      (flags['anon'] ?? Platform.environment['SUPABASE_ANON_KEY'] ?? '').trim();
  final password =
      (flags['password'] ?? Platform.environment['DEMO_PASSWORD'] ?? '').trim();
  if (url.isEmpty || anon.isEmpty || password.isEmpty) {
    stderr.writeln(
        'usage: dart run tool/schema_probe.dart --url=... --anon=... --password=...');
    exit(2);
  }

  final expected = _parseExpected(
      File('supabase/schema.sql').existsSync()
          ? File('supabase/schema.sql').readAsStringSync()
          : File('../supabase/schema.sql').readAsStringSync());

  final client = SupabaseClient(url, anon);
  await client.auth.signInWithPassword(email: _coachEmail, password: password);

  final missing = <String, List<String>>{};
  final noTable = <String>[];

  for (final entry in expected.entries) {
    for (final col in entry.value) {
      try {
        await client.from(entry.key).select(col).limit(0);
      } on PostgrestException catch (e) {
        if (e.code == '42P01') {
          noTable.add(entry.key);
          break;
        }
        if (e.code == '42703') {
          missing.putIfAbsent(entry.key, () => []).add(col);
        } else {
          stdout.writeln('?? ${entry.key}.$col -> ${e.code} ${e.message}');
        }
      }
    }
  }

  if (noTable.isNotEmpty) {
    stdout.writeln('TABLE MISSING: ${noTable.join(', ')}');
  }
  if (missing.isEmpty && noTable.isEmpty) {
    stdout.writeln('every expected column is present');
  } else {
    for (final e in missing.entries) {
      stdout.writeln('${e.key}: ${e.value.join(', ')}');
    }
  }
  await client.auth.signOut();
  exit(missing.isEmpty && noTable.isEmpty ? 0 : 1);
}

/// Column names per table, from `create table if not exists` bodies plus
/// `alter table ... add column if not exists` lines.
Map<String, List<String>> _parseExpected(String schema) {
  final out = <String, List<String>>{};
  final tableRe =
      RegExp(r'create table if not exists public\.(\w+)\s*\((.*?)\n\);',
          dotAll: true);
  for (final m in tableRe.allMatches(schema)) {
    final table = m.group(1)!;
    final cols = <String>[];
    for (final raw in m.group(2)!.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('--')) continue;
      if (RegExp(r'^(constraint|primary key|unique|check|foreign key)\b',
              caseSensitive: false)
          .hasMatch(line)) {
        continue;
      }
      final cm = RegExp(r'^(\w+)\s').firstMatch(line);
      if (cm != null) cols.add(cm.group(1)!);
    }
    out[table] = cols;
  }
  final addRe =
      RegExp(r'alter table public\.(\w+)\s+add column if not exists (\w+)');
  for (final m in addRe.allMatches(schema)) {
    out.putIfAbsent(m.group(1)!, () => []).add(m.group(2)!);
  }
  return out;
}
