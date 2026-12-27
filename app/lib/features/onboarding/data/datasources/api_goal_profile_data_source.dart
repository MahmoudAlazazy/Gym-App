import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json_number.dart';
import '../../domain/entities/goal_profile.dart';
import '../../domain/repositories/goal_profile_repository.dart';

/// The questionnaire through the FIT CLUB API.
///
/// The app's four goals and the API's four are the same four under different
/// names, so the mapping lives here and nowhere else. A save is a new row, as
/// it was on the old authority: the history is what the coach reads, and the
/// newest row is the current one.
class ApiGoalProfileDataSource implements GoalProfileRepository {
  const ApiGoalProfileDataSource(this._api);

  final ApiClient _api;

  /// The API's word for each goal.
  static const _goalToApi = <FitnessGoal, String>{
    FitnessGoal.loseWeight: 'lose_fat',
    FitnessGoal.buildMuscle: 'build_muscle',
    FitnessGoal.getInShape: 'recomp',
    FitnessGoal.generalFitness: 'maintain',
  };

  static const _goalFromApi = <String, FitnessGoal>{
    'lose_fat': FitnessGoal.loseWeight,
    'build_muscle': FitnessGoal.buildMuscle,
    'recomp': FitnessGoal.getInShape,
    'maintain': FitnessGoal.generalFitness,
  };

  @override
  Future<GoalProfile?> load() async {
    final data = await _api.get('/api/v1/client/goal-profile');
    if (data is! Map<String, dynamic>) return null;
    final latest = data['latest'];
    if (latest is! Map<String, dynamic>) return null;
    return _map(latest);
  }

  @override
  Future<GoalProfile> save(GoalAnswers answers) async {
    final goal = answers.goal;
    if (goal == null) {
      throw const AppException(
          'A goal is needed before the answers can be saved.',
          code: 'incomplete');
    }
    final body = <String, dynamic>{
      'goal': _goalToApi[goal],
      if (answers.weightKg != null) 'weight_kg': answers.weightKg,
      if (answers.heightCm != null) 'height_cm': answers.heightCm,
      if (answers.age != null) 'age': answers.age,
      if (answers.daysPerWeek != null) 'days_per_week': answers.daysPerWeek,
      if (answers.experience != null)
        'experience_level': answers.experience!.dbValue,
      if (answers.environment != null) 'place': answers.environment!.dbValue,
      if (_injuries(answers.injuries).isNotEmpty)
        'injuries': _injuries(answers.injuries),
    };
    final data = await _api.post('/api/v1/client/goal-profile', body: body);
    if (data is! Map<String, dynamic>) {
      throw const AppException(
          'The answers were not stored: nothing came back.',
          code: 'not-saved');
    }
    final profile = data['profile'];
    if (profile is! Map<String, dynamic>) {
      throw const AppException(
          'The answers were not stored: nothing came back.',
          code: 'not-saved');
    }
    return _map(profile);
  }

  /// The API keeps injuries as a list; the questionnaire collects one line.
  static List<String> _injuries(String? raw) {
    if (raw == null) return const [];
    return raw
        .split(RegExp(r'[\n,;]'))
        .map((item) => item.trim())
        .where((item) => item.length >= 2)
        .toList();
  }

  GoalProfile _map(Map<String, dynamic> row) {
    final createdAt =
        DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
            DateTime.now();
    final injuries = row['injuries'];
    final answers = GoalAnswers(
      goal: _goalFromApi[row['goal'] as String? ?? ''],
      weightKg: jsonDouble(row['weight_kg']),
      heightCm: jsonDouble(row['height_cm']),
      age: jsonInt(row['age']),
      experience: ExperienceLevel.parse(row['experience_level'] as String?),
      daysPerWeek: jsonInt(row['days_per_week']),
      environment: TrainingEnvironment.parse(row['place'] as String?),
      injuries:
          injuries is List && injuries.isNotEmpty ? injuries.join(', ') : null,
      preferredTime: null,
      complete: row['days_per_week'] != null && row['weight_kg'] != null,
    );
    return GoalProfile(
      answers: answers,
      createdAt: createdAt,
      // The API has one row per save and no draft flag: the questionnaire is
      // finished on the save that carries the body numbers and the days.
      completedAt: answers.complete ? createdAt : null,
    );
  }
}
