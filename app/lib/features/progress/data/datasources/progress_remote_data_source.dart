import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/progress_summary.dart';

/// Reads the client's own logs. One query, grouped in Dart: the volume of a set
/// is reps x weight, which SQL would have to null-guard anyway, and the row
/// count here is small by construction (a week of sets, not a year).
class ProgressRemoteDataSource {
  const ProgressRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<ProgressSummary> load() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('No signed-in user; progress needs one.');
    }

    final List<Map<String, dynamic>> rows = await _client
        .from('workout_logs')
        .select('set_number, reps, weight_kg, completed_at, '
            'workout_assignments(workouts(title))')
        .eq('client_id', userId)
        .order('completed_at', ascending: false)
        .limit(400);

    if (rows.isEmpty) {
      return const ProgressSummary(
        sessions: [],
        totalSets: 0,
        totalVolumeKg: 0,
        weekSets: [0, 0, 0, 0, 0, 0, 0],
      );
    }

    final bySession = <String, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      final at = DateTime.parse(row['completed_at'] as String).toLocal();
      final key = '${at.year}-${at.month}-${at.day}-${_title(row)}';
      bySession.putIfAbsent(key, () => []).add(row..['_at'] = at);
    }

    final sessions = <ProgressSession>[];
    for (final entry in bySession.entries) {
      var sets = 0;
      var volume = 0.0;
      for (final row in entry.value) {
        sets++;
        final reps = (row['reps'] as num?)?.toInt() ?? 0;
        final weight = (row['weight_kg'] as num?)?.toDouble() ?? 0;
        volume += reps * weight;
      }
      sessions.add(ProgressSession(
        completedAt: entry.value.first['_at'] as DateTime,
        title: _title(entry.value.first),
        sets: sets,
        volumeKg: volume,
      ));
    }
    sessions.sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final today = DateTime.now();
    final weekSets = List<int>.filled(7, 0);
    for (final row in rows) {
      final at = row['_at'] as DateTime;
      final daysAgo = DateTime(today.year, today.month, today.day)
          .difference(DateTime(at.year, at.month, at.day))
          .inDays;
      if (daysAgo >= 0 && daysAgo < 7) {
        weekSets[6 - daysAgo]++;
      }
    }

    return ProgressSummary(
      sessions: sessions.take(20).toList(),
      totalSets: rows.length,
      totalVolumeKg: sessions.fold(0.0, (sum, s) => sum + s.volumeKg),
      weekSets: weekSets,
    );
  }

  static String _title(Map<String, dynamic> row) {
    final assignment = row['workout_assignments'];
    if (assignment is Map<String, dynamic>) {
      final workout = assignment['workouts'];
      if (workout is Map<String, dynamic>) {
        final title = workout['title'];
        if (title is String && title.isNotEmpty) return title;
      }
    }
    return 'Workout';
  }
}
