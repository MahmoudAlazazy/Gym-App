import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/goal_profile.dart';

/// Reads and writes `public.client_goal_profiles`.
///
/// A save is always a new row, never an update: a change of goal is history the
/// coach can read. The current row is the newest one for the client, and the
/// `current_goal_profile` view is where both sides get that definition from, so
/// the app and the coach screen can never disagree about which row is current.
class GoalProfileRemoteDataSource {
  const GoalProfileRemoteDataSource(this._client);

  final SupabaseClient _client;

  static const _columns = 'id, client_id, goal, weight_kg, height_cm, age, '
      'experience, days_per_week, environment, injuries, preferred_time, '
      'completed_at, created_at';

  Future<GoalProfile?> load() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;
    final List<Map<String, dynamic>> rows = await _client
        .from('current_goal_profile')
        .select(_columns)
        .eq('client_id', userId)
        .limit(1);
    if (rows.isEmpty) return null;
    return _map(rows.first);
  }

  Future<GoalProfile> save(GoalAnswers answers) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AppException('Sign in before answering the questionnaire.',
          code: 'auth');
    }
    final goal = answers.goal;
    if (goal == null) {
      throw const AppException(
          'A goal is needed before the answers can be saved.',
          code: 'incomplete');
    }
    final payload = <String, dynamic>{
      'client_id': userId,
      'goal': goal.dbValue,
      if (answers.weightKg != null) 'weight_kg': answers.weightKg,
      if (answers.heightCm != null) 'height_cm': answers.heightCm,
      if (answers.age != null) 'age': answers.age,
      if (answers.experience != null) 'experience': answers.experience!.dbValue,
      if (answers.daysPerWeek != null) 'days_per_week': answers.daysPerWeek,
      if (answers.environment != null)
        'environment': answers.environment!.dbValue,
      if (answers.injuries != null) 'injuries': answers.injuries,
      if (answers.preferredTime != null)
        'preferred_time': answers.preferredTime,
      if (answers.complete)
        'completed_at': DateTime.now().toUtc().toIso8601String(),
    };

    final List<Map<String, dynamic>> rows = await _client
        .from('client_goal_profiles')
        .insert(payload)
        .select(_columns)
        .limit(1);
    if (rows.isEmpty) {
      throw const AppException('The answers were not stored: no row came back.',
          code: 'not-saved');
    }
    return _map(rows.first);
  }

  GoalProfile _map(Map<String, dynamic> row) => GoalProfile(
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
}
