import '../../../../core/network/api_client.dart';
import '../../domain/entities/progress_summary.dart';
import 'progress_remote_data_source.dart';

/// The client's training numbers through the FIT CLUB API.
///
/// The API groups the logged sets by day and workout for it, so nothing is
/// recomputed here: a session row is a day's work on one workout, and the
/// seven-day bars come back oldest first, which is the order the chart draws.
class ApiProgressDataSource implements ProgressRemoteDataSource {
  const ApiProgressDataSource(this._api);

  final ApiClient _api;

  double _num(Object? v) =>
      v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);
  int _int(Object? v) =>
      v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? 0 : 0);

  DateTime _day(Object? raw) {
    final text = raw as String? ?? '';
    final parsed =
        text.length >= 10 ? DateTime.tryParse(text.substring(0, 10)) : null;
    final date = parsed ?? DateTime.now();
    return DateTime(date.year, date.month, date.day);
  }

  @override
  Future<ProgressSummary> load() async {
    final data = await _api.get('/api/v1/client/progress');
    final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};

    final sessions = [
      for (final row in (map['sessions'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>())
        ProgressSession(
          completedAt: _day(row['day']),
          title: row['title'] as String? ?? 'Workout',
          sets: _int(row['sets']),
          volumeKg: _num(row['volume_kg']),
        ),
    ];

    final week = (map['week_sets'] as List<dynamic>? ?? const <dynamic>[])
        .map(_int)
        .toList();
    final weekSets = week.length == 7 ? week : <int>[0, 0, 0, 0, 0, 0, 0];

    return ProgressSummary(
      sessions: sessions,
      totalSets: sessions.fold(0, (sum, s) => sum + s.sets),
      totalVolumeKg: sessions.fold(0.0, (sum, s) => sum + s.volumeKg),
      weekSets: weekSets,
    );
  }
}
