import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/services/document_picker.dart';
import '../../../../core/services/video_picker.dart';
import '../../../../core/services/media_shrink.dart';
import '../domain/entities/coach_meal.dart';
import '../domain/entities/meal_entry.dart';

/// The meal he is about to send: the photo, the slot, the name and the
/// calories, and which library meal it came from.
///
/// It was four setState calls on the screen. The screen listens now.
class MealCheckInController extends ChangeNotifier {
  MealCheckInController({
    required this.picker,
    required this.initialSlot,
    required this.initialPhoto,
    String? initialNote,
  }) {
    slot = initialSlot;
    note.text = initialNote ?? '';
  }

  final DocumentPicker picker;

  /// The photo handed in with the route, drawn until he takes one here.
  final Uint8List? initialPhoto;

  final MealSlot initialSlot;

  /// The photo he just took or chose, on top of any handed in with the route.
  Uint8List? photo;

  /// What the chooser said when it refused a file, so the screen can say it.
  String? photoError;

  late MealSlot slot;

  final TextEditingController note = TextEditingController();
  final TextEditingController calories = TextEditingController();

  CoachMeal? picked;

  Uint8List? get bytes => photo ?? initialPhoto;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    note.dispose();
    calories.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  void chooseSlot(MealSlot next) => _change(() => slot = next);

  /// Opens the phone's own chooser and puts what came back in the frame.
  Future<void> pickPhoto() async {
    try {
      final chosen = await picker.pick();
      if (_disposed || chosen == null) return;
      // A plate does not need five megabytes: the photo is resized and
      // re-encoded here, so the upload is the seconds he asked for.
      _change(() => photo = MediaShrink.photo(chosen.bytes));
    } on AppPickerException catch (e) {
      if (_disposed) return;
      _change(() => photoError = e.code);
    }
  }

  /// A meal from his coach's library fills the name and the calories, and he
  /// can still adjust both before sending.
  void pickFromLibrary(CoachMeal meal) => _change(() {
        picked = meal;
        calories.text = meal.kcal.round().toString();
        if (note.text.trim().isEmpty) note.text = meal.displayName;
      });
}
