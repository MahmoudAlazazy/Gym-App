// Typed route arguments.
//
// Every route that needs data takes one of these instead of a raw map or a
// bare string, and [RouteArgs.require] is the only place a cast happens: a
// route that is opened without its argument lands on the route error screen
// instead of throwing inside a widget's build.


// The assignment the client tapped: the workout detail and the session both
// need it, and neither can open without it.

import '../../../features/meals/domain/entities/meal_entry.dart';
import '../../../features/memberships/domain/entities/membership_plan.dart';
import '../../../features/workouts/domain/repositories/session_repository.dart';

class WorkoutArgs {
  const WorkoutArgs(this.assignmentId);

  final String assignmentId;
}

/// A plan and the coach it belongs to, on the way to a checkout.
class CheckoutArgs {
  const CheckoutArgs({required this.plan, this.coachName});

  final MembershipPlan plan;
  final String? coachName;
}

/// The coach whose memberships were opened, and the tier whose row was tapped.
/// The tier is optional: the section heading opens the same screen with nothing
/// picked.
class MembershipDetailArgs {
  const MembershipDetailArgs({required this.coachId, this.coachName, this.planId});

  final String coachId;
  final String? coachName;
  final String? planId;
}

/// Which meal slot the check-in was opened for.
class MealCheckInArgs {
  const MealCheckInArgs(this.slot);

  final MealSlot slot;
}

/// One exercise, opened from the catalogue.
class ExerciseArgs {
  const ExerciseArgs({
    required this.name,
    this.targetMuscle,
    this.secondaryMuscles = const [],
    this.bodyPart,
    this.equipment,
    this.instructions = const [],
    this.setsReps,
    this.mediaUrl,
    this.mediaClipUrl,
  });

  final String name;
  final String? targetMuscle;
  final List<String> secondaryMuscles;
  final String? bodyPart;
  final String? equipment;
  final List<String> instructions;
  final String? setsReps;

  /// The catalogue's still and its three-second clip, as full URLs.
  final String? mediaUrl;
  final String? mediaClipUrl;
}

/// A client's plan: the sessions the coach assigned.
class ClientPlanArgs {
  const ClientPlanArgs({required this.sessions, this.coachName});

  final List<AssignedSession> sessions;
  final String? coachName;
}

/// The one cast in the app.
abstract final class RouteArgs {
  /// The argument of type [T], or null when the route was opened without one.
  static T? maybe<T>(Object? arguments) => arguments is T ? arguments : null;

  /// The argument of type [T]. Null when it is missing or the wrong type, which
  /// the caller turns into the route error screen rather than a crash.
  static T? require<T>(Object? arguments) => arguments is T ? arguments : null;
}
