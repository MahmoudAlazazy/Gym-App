import 'package:flutter/material.dart';

import '../../catalogue/domain/entities/catalogue_exercise.dart';
import '../data/datasources/api_own_workout_source.dart';

/// The plan he is building himself: the name, the exercises with their sets and
/// weights, and whether a save is running or failed.
///
/// It was nine setState calls on the screen. The screen listens now and keeps
/// the save's navigation.
class OwnPlanBuilderController extends ChangeNotifier {
  OwnPlanBuilderController({
    required String? initialTitle,
    required List<OwnWorkoutItem> initialItems,
  })  : title = TextEditingController(text: initialTitle ?? ''),
        items = [...initialItems];

  final TextEditingController title;
  final List<OwnWorkoutItem> items;
  bool saving = false;
  String? error;

  bool _disposed = false;

  bool get canSave =>
      title.text.trim().length >= 2 && items.isNotEmpty && !saving;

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

  /// A keystroke in the name: nothing changes but whether it can be saved.
  void retitle() => _change(() {});

  void setSaving(bool value) => _change(() => saving = value);

  void setError(String? message) => _change(() => error = message);

  void remove(int index) => _change(() => items.removeAt(index));

  void replace(int index, OwnWorkoutItem item) =>
      _change(() => items[index] = item);

  void setWeight(int index, OwnWorkoutItem item, double? value) {
    if (value == null) return;
    _change(() => items[index] = item.copyWith(weightKg: value.clamp(0, 1000)));
  }

  /// Adds the exercises he picked, skipping any already in the list.
  void addPicked(List<CatalogueExercise> picked) => _change(() {
        for (final exercise in picked) {
          if (items.any((i) => i.catalogueId == exercise.id)) continue;
          items.add(OwnWorkoutItem(
            name: exercise.name,
            nameAr: exercise.nameAr,
            catalogueId: exercise.id,
            stillUrl: exercise.mediaUrl,
          ));
        }
      });
}
