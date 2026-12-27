import 'package:flutter/material.dart';

import '../domain/entities/workout_draft.dart';
import '../domain/plan_seed.dart';
import 'screens/workout_builder_screen.dart';

/// The workout the coach is building: the picked exercises with their sets,
/// reps and rest, the name, and whether a save is running.
///
/// It was nine setState calls on the screen. The screen listens now.
class WorkoutBuilderController extends ChangeNotifier {
  WorkoutBuilderController({
    required List<BuilderItem> items,
    required String title,
    this.seed,
  })  : items = _seeded(items, seed),
        title = TextEditingController(text: title);

  /// The coach's starting numbers, applied only to exercises he has not touched
  /// yet: an item still carrying the builder's own defaults takes the seed's.
  final PlanSeed? seed;

  final List<BuilderItem> items;
  final TextEditingController title;
  bool saving = false;

  bool _disposed = false;

  static List<BuilderItem> _seeded(List<BuilderItem> items, PlanSeed? seed) {
    if (seed == null) return [...items];
    return [
      for (final item in items)
        if (item.sets == 3 && item.reps == '10' && item.restSeconds == 60)
          BuilderItem(
            catalogueId: item.catalogueId,
            name: item.name,
            sets: seed.sets,
            reps: '${seed.reps}',
            restSeconds: seed.restSeconds,
          )
        else
          item,
    ];
  }

  @override
  void dispose() {
    _disposed = true;
    title.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  void setSaving(bool value) => _change(() => saving = value);

  void remove(int index) => _change(() => items.removeAt(index));

  void move(int from, int to) => _change(() {
        if (to > from) to -= 1;
        items.insert(to, items.removeAt(from));
      });

  void addSet(int index) => _change(() => items[index].sets++);

  void removeSet(int index) {
    if (items[index].sets <= 1) return;
    _change(() => items[index].sets--);
  }

  void setReps(int index, String reps) =>
      _change(() => items[index].reps = reps);

  void addRest(int index) => _change(() => items[index].restSeconds += 15);

  void removeRest(int index) {
    if (items[index].restSeconds < 15) return;
    _change(() => items[index].restSeconds -= 15);
  }

  /// The draft as the save sends it.
  WorkoutDraft draft(String name) => WorkoutDraft(
        title: name,
        items: [
          for (final i in items)
            WorkoutItemDraft(
              catalogueId: i.catalogueId,
              name: i.name,
              sets: i.sets,
              reps: i.reps,
              restSeconds: i.restSeconds,
            ),
        ],
      );
}
