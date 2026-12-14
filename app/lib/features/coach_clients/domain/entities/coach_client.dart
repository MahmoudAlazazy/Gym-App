import '../../../onboarding/domain/entities/goal_profile.dart';

/// One client on the coach's list.
class CoachClient {
  const CoachClient({
    required this.id,
    this.fullName,
    this.avatarUrl,
    this.goal,
    this.programTitle,
    this.programWeek,
    this.programWeeks,
    this.sessionsThisWeek = 0,
    this.lastTrainedOn,
    this.goalProfile,
  });

  final String id;
  final String? fullName;
  final String? avatarUrl;

  /// The client's own goal answer, in the database spelling.
  final String? goal;

  /// The newest set of questionnaire answers, or null when he has not filled
  /// it in yet. A draft counts as answers; [GoalProfile.isComplete] says
  /// whether he finished.
  final GoalProfile? goalProfile;

  final String? programTitle;

  /// 1-based week of the program he is in, when one is assigned.
  final int? programWeek;
  final int? programWeeks;

  final int sessionsThisWeek;
  final DateTime? lastTrainedOn;

  bool get hasProgram => programTitle != null;

  /// The first letter of the name, for the avatar placeholder. Null when there
  /// is no name to take it from.
  String? get initial {
    final name = fullName?.trim();
    if (name == null || name.isEmpty) return null;
    return name.substring(0, 1).toUpperCase();
  }
}
