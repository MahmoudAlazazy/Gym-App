import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../onboarding/domain/entities/goal_profile.dart';
import '../../domain/entities/coach_client.dart';

/// The coach's clients, read from his own side of the data.
///
/// A client appears here only while his subscription is active: that is what
/// `is_my_client()` checks, and it is also what lets the coach read the client's
/// profile row at all. Four reads, all with named columns, run together and are
/// joined in Dart rather than in a view.
class CoachClientsRemoteDataSource {
  const CoachClientsRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<List<CoachClient>> myClients() async {
    final coachId = _client.auth.currentUser?.id;
    if (coachId == null) {
      throw StateError('No signed-in user; the client list needs the coach.');
    }

    final List<Map<String, dynamic>> subs = await _client
        .from('subscriptions')
        .select('client_id')
        .eq('coach_id', coachId)
        .eq('status', 'active');
    if (subs.isEmpty) return const [];
    final clientIds = <String>{
      for (final row in subs)
        if (row['client_id'] != null) row['client_id'] as String,
    };

    final results = await Future.wait<Object?>([
      _profiles(clientIds),
      _assignments(coachId),
      _programs(coachId),
      _goalProfiles(clientIds),
    ]);
    final profiles = results[0] as Map<String, _ProfileRow>;
    final assignments = results[1] as List<_AssignmentRow>;
    final programs = results[2] as Map<String, _ProgramRow>;
    final goals = results[3] as Map<String, GoalProfile>;

    final today = DateTime.now();
    final monday = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: today.weekday - 1));

    final clients = <CoachClient>[];
    for (final id in clientIds) {
      final profile = profiles[id];
      final mine = assignments.where((a) => a.clientId == id).toList();
      final done = mine.where((a) => a.status == 'done').toList()
        ..sort((a, b) => b.scheduledFor.compareTo(a.scheduledFor));
      final program = _latestProgram(mine, programs);
      clients.add(CoachClient(
        id: id,
        fullName: profile?.fullName,
        avatarUrl: profile?.avatarUrl,
        goal: profile?.goal,
        programTitle: program?.title,
        programWeek: program == null ? null : _weekOf(program, mine, today),
        programWeeks: program?.weeks,
        sessionsThisWeek: done.where((a) => !a.scheduledFor.isBefore(monday)).length,
        lastTrainedOn: done.isEmpty ? null : done.first.scheduledFor,
        goalProfile: goals[id],
      ));
    }
    clients.sort((a, b) {
      final left = a.fullName?.toLowerCase() ?? '';
      final right = b.fullName?.toLowerCase() ?? '';
      return left.compareTo(right);
    });
    return clients;
  }

  Future<Map<String, _ProfileRow>> _profiles(Set<String> ids) async {
    List<Map<String, dynamic>> rows;
    try {
      rows = await _client
          .from('profiles')
          .select('id, full_name, avatar_url, goal')
          .inFilter('id', ids.toList());
    } on PostgrestException catch (e) {
      if (e.code != '42703') rethrow;
      rows = await _client
          .from('profiles')
          .select('id, full_name, avatar_url')
          .inFilter('id', ids.toList());
    }
    return {
      for (final row in rows)
        row['id'] as String: _ProfileRow(
          fullName: row['full_name'] as String?,
          avatarUrl: row['avatar_url'] as String?,
          goal: row['goal'] as String?,
        ),
    };
  }

  Future<List<_AssignmentRow>> _assignments(String coachId) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('workout_assignments')
        .select('client_id, program_id, scheduled_for, status')
        .eq('coach_id', coachId);
    return [
      for (final row in rows)
        if (row['client_id'] != null && row['scheduled_for'] != null)
          _AssignmentRow(
            clientId: row['client_id'] as String,
            programId: row['program_id'] as String?,
            scheduledFor: DateTime.parse(row['scheduled_for'] as String),
            status: row['status'] as String? ?? 'scheduled',
          ),
    ];
  }

  /// The current answers for these clients, through the same view the client's
  /// own screen reads, so both sides mean the same row by "current". A project
  /// without the table yet answers with an empty map rather than failing the
  /// whole list: the coach still needs his clients.
  Future<Map<String, GoalProfile>> _goalProfiles(Set<String> clientIds) async {
    try {
      final List<Map<String, dynamic>> rows = await _client
          .from('current_goal_profile')
          .select('client_id, goal, weight_kg, height_cm, age, experience, '
              'days_per_week, environment, injuries, preferred_time, '
              'completed_at, created_at')
          .inFilter('client_id', clientIds.toList());
      return {
        for (final row in rows)
          if (row['client_id'] != null) row['client_id'] as String: _goal(row),
      };
    } on PostgrestException catch (e) {
      if (e.code == '42P01' || e.code == 'PGRST205') return const {};
      rethrow;
    }
  }

  GoalProfile _goal(Map<String, dynamic> row) => GoalProfile(
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        completedAt: row['completed_at'] == null
            ? null
            : DateTime.parse(row['completed_at'] as String).toLocal(),
        answers: GoalAnswers(
          goal: FitnessGoal.parse(row['goal'] as String?),
          weightKg: (row['weight_kg'] as num?)?.toDouble(),
          heightCm: (row['height_cm'] as num?)?.toDouble(),
          age: (row['age'] as num?)?.toInt(),
          experience: ExperienceLevel.parse(row['experience'] as String?),
          daysPerWeek: (row['days_per_week'] as num?)?.toInt(),
          environment: TrainingEnvironment.parse(row['environment'] as String?),
          injuries: row['injuries'] as String?,
          preferredTime: row['preferred_time'] as String?,
          complete: row['completed_at'] != null,
        ),
      );

  Future<Map<String, _ProgramRow>> _programs(String coachId) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('training_programs')
        .select('id, title, weeks')
        .eq('coach_id', coachId);
    return {
      for (final row in rows)
        row['id'] as String: _ProgramRow(
          title: row['title'] as String,
          weeks: (row['weeks'] as num?)?.toInt() ?? 4,
        ),
    };
  }

  _ProgramRow? _latestProgram(List<_AssignmentRow> mine, Map<String, _ProgramRow> programs) {
    final withProgram = mine.where((a) => a.programId != null).toList()
      ..sort((a, b) => b.scheduledFor.compareTo(a.scheduledFor));
    if (withProgram.isEmpty) return null;
    final programId = withProgram.first.programId;
    return programId == null ? null : programs[programId];
  }

  /// The program week he is in now, counted from its first scheduled day.
  int _weekOf(_ProgramRow program, List<_AssignmentRow> mine, DateTime today) {
    final dates = mine
        .where((a) => a.programId != null)
        .map((a) => a.scheduledFor)
        .toList()
      ..sort();
    if (dates.isEmpty) return 1;
    final elapsed = DateTime(today.year, today.month, today.day)
        .difference(DateTime(dates.first.year, dates.first.month, dates.first.day))
        .inDays;
    final week = elapsed < 0 ? 1 : elapsed ~/ 7 + 1;
    return week > program.weeks ? program.weeks : week;
  }
}

class _ProfileRow {
  const _ProfileRow({this.fullName, this.avatarUrl, this.goal});

  final String? fullName;
  final String? avatarUrl;
  final String? goal;
}

class _AssignmentRow {
  const _AssignmentRow({
    required this.clientId,
    required this.scheduledFor,
    required this.status,
    this.programId,
  });

  final String clientId;
  final String? programId;
  final DateTime scheduledFor;
  final String status;
}

class _ProgramRow {
  const _ProgramRow({required this.title, required this.weeks});

  final String title;
  final int weeks;
}
