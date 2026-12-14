import '../../sessions/domain/coach_session.dart';
import 'coach_client.dart';

/// A meal the client checked in, as the coach sees it: the photo, the note and
/// the calories he recorded. The photo URL is a short-lived signed link.
class MealCheckIn {
  const MealCheckIn({
    required this.id,
    required this.mealType,
    required this.takenAt,
    this.note,
    this.calories,
    this.photoUrl,
    this.libraryMealName,
  });

  final String id;

  /// 'breakfast', 'lunch', 'dinner' or 'snack'.
  final String mealType;
  final DateTime takenAt;
  final String? note;
  final int? calories;
  final String? photoUrl;

  /// The library meal he picked it from, when he picked one.
  final String? libraryMealName;
}

/// Everything the coach's client screen shows, loaded in one pass.
class ClientDetail {
  const ClientDetail({
    required this.client,
    this.upcoming = const [],
    this.recentDone = const [],
    this.recentMeals = const [],
  });

  final CoachClient client;
  final List<Assignment> upcoming;
  final List<Assignment> recentDone;
  final List<MealCheckIn> recentMeals;
}
