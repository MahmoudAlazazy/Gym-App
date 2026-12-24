import 'nutrition_target.dart';
import 'target_suggestion.dart';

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
    this.suggested,
    this.waitingForCoach = false,
  });

  static const empty = TargetsView(hasCoach: false);

  final bool hasCoach;
  final String? coachName;
  final NutritionTarget? target;

  /// The numbers the server worked out for this client, from the answers on
  /// file. They are a suggestion until a coach approves them, but they are the
  /// product's suggestion: the app shows these and does not compute its own.
  final TargetSuggestion? suggested;

  /// With a coach and no target from him yet, the screen says so rather than
  /// offering the client an action that is not his.
  final bool waitingForCoach;
}
