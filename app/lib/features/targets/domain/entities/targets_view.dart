import 'nutrition_target.dart';

/// What the targets screen gets from the server in one read: whether a coach is
/// setting the numbers, and the target the client is on.
///
/// With a coach the numbers are his, and the client only reads them. Without
/// one the client is on his own, and a target he accepted himself is his.
class TargetsView {
  const TargetsView({
    required this.hasCoach,
    this.coachName,
    this.target,
    this.waitingForCoach = false,
  });

  static const empty = TargetsView(hasCoach: false);

  final bool hasCoach;
  final String? coachName;
  final NutritionTarget? target;

  /// With a coach and no target from him yet, the screen says so rather than
  /// offering the client an action that is not his.
  final bool waitingForCoach;
}
