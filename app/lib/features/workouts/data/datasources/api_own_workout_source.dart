import '../../../../core/network/api_client.dart';

/// One exercise he put in a workout he is building.
class OwnWorkoutItem {
  const OwnWorkoutItem({
    required this.name,
    this.catalogueId,
    this.nameAr,
    this.stillUrl,
    this.sets = 3,
    this.repLow = 10,
    this.repHigh = 10,
    this.restSeconds = 60,
    this.weightKg,
    this.note,
    this.exerciseId,
  });

  final String name;
  final String? nameAr;
  final String? catalogueId;
  final String? stillUrl;
  final int sets;
  final int repLow;
  final int repHigh;
  final int restSeconds;
  final double? weightKg;

  /// His ملاحظة: a line about this movement, saved with the routine.
  final String? note;

  /// Set once the row exists on the server, when he edits a workout he saved.
  final String? exerciseId;

  OwnWorkoutItem copyWith({
    int? sets,
    int? repLow,
    int? repHigh,
    int? restSeconds,
    double? weightKg,
    String? note,
    bool clearWeight = false,
  }) =>
      OwnWorkoutItem(
        name: name,
        nameAr: nameAr,
        catalogueId: catalogueId,
        stillUrl: stillUrl,
        sets: sets ?? this.sets,
        repLow: repLow ?? this.repLow,
        repHigh: repHigh ?? this.repHigh,
        restSeconds: restSeconds ?? this.restSeconds,
        weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
        note: note ?? this.note,
        exerciseId: exerciseId,
      );

  /// The prescription as the API stores it: one string, a range when the two
  /// ends differ.
  String get reps => repLow == repHigh ? '$repLow' : '$repLow-$repHigh';

  Map<String, dynamic> toJson() => {
        if (catalogueId != null) 'catalogue_id': catalogueId,
        'name': name,
        'sets': sets,
        'reps': reps,
        'rest_seconds': restSeconds,
        if (weightKg != null) 'target_weight_kg': weightKg,
        if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      };
}

/// A workout he built himself, on its way to the API.
class OwnWorkoutDraft {
  const OwnWorkoutDraft(
      {required this.title, required this.items, this.scheduledFor});

  final String title;
  final List<OwnWorkoutItem> items;

  /// The day he trains it. Null means today, which is what the API defaults to.
  final String? scheduledFor;

  Map<String, dynamic> toJson() => {
        'title': title,
        if (scheduledFor != null) 'scheduled_for': scheduledFor,
        'exercises': [for (final item in items) item.toJson()],
      };
}

/// Writes a workout the client built himself: create it, rename it, change one
/// exercise, add one, take one off, or delete it.
///
/// Every one of these is refused by the API unless the workout's created_by is
/// him, so a coach's plan cannot be edited from here.
class ApiOwnWorkoutSource {
  const ApiOwnWorkoutSource(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> create(OwnWorkoutDraft draft) async {
    final data =
        await _api.post('/api/v1/client/workouts', body: draft.toJson());
    return _map(data);
  }

  Future<Map<String, dynamic>> rename(String workoutId, String title) async {
    final data = await _api
        .patch('/api/v1/client/workouts/$workoutId', body: {'title': title});
    return _map(data);
  }

  Future<Map<String, dynamic>> updateExercise(
    String workoutId,
    String exerciseId, {
    required int sets,
    required String reps,
    required int restSeconds,
    double? weightKg,
  }) async {
    final data = await _api.patch(
      '/api/v1/client/workouts/$workoutId/exercises/$exerciseId',
      body: {
        'sets': sets,
        'reps': reps,
        'rest_seconds': restSeconds,
        'target_weight_kg': weightKg,
      },
    );
    return _map(data);
  }

  Future<Map<String, dynamic>> addExercise(
      String workoutId, OwnWorkoutItem item) async {
    final data = await _api.post(
      '/api/v1/client/workouts/$workoutId/exercises',
      body: item.toJson(),
    );
    return _map(data);
  }

  Future<void> removeExercise(String workoutId, String exerciseId) =>
      _api.delete('/api/v1/client/workouts/$workoutId/exercises/$exerciseId');

  /// Archives it: the assignments and the sets he logged behind it stay in his
  /// history.
  Future<void> delete(String workoutId) =>
      _api.delete('/api/v1/client/workouts/$workoutId');

  Map<String, dynamic> _map(Object? data) => data is Map
      ? data.map((key, value) => MapEntry('$key', value))
      : const {};
}
