import 'package:flutter/foundation.dart';

import '../domain/entities/nutrition_target.dart';
import '../domain/entities/target_suggestion.dart';

/// The four numbers on the targets page, the one he approved, and whether a
/// save is running or failed.
///
/// It was eight setState calls on the screen. The screen listens now.
class TargetsController extends ChangeNotifier {
  TargetsController({required this.suggestion, required this.approve});

  final TargetSuggestion suggestion;

  /// Null with no backend: nothing can be approved, and the page says so.
  final Future<NutritionTarget> Function(
      int kcal, int protein, int carb, int fat)? approve;

  late int kcal = suggestion.energyKcal;
  late int protein = suggestion.proteinG;
  late int carb = suggestion.carbG;
  late int fat = suggestion.fatG;

  bool saving = false;
  String? error;
  NutritionTarget? approved;

  bool _disposed = false;

  /// True when the numbers on screen are not the ones he was suggested.
  bool get changed =>
      kcal != suggestion.energyKcal ||
      protein != suggestion.proteinG ||
      carb != suggestion.carbG ||
      fat != suggestion.fatG;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  void setKcal(int value) => _change(() => kcal = value);
  void setProtein(int value) => _change(() => protein = value);
  void setCarb(int value) => _change(() => carb = value);
  void setFat(int value) => _change(() => fat = value);

  /// Sends the four numbers. [failureText] builds the sentence for a refusal, in
  /// the page's language, so this stays out of the language table.
  Future<void> run(String Function(Object error) failureText) async {
    final send = approve;
    if (send == null) return;
    _change(() {
      saving = true;
      error = null;
    });
    try {
      final saved = await send(kcal, protein, carb, fat);
      if (_disposed) return;
      _change(() => approved = saved);
    } catch (e) {
      if (_disposed) return;
      _change(() => error = failureText(e));
    } finally {
      if (!_disposed) _change(() => saving = false);
    }
  }
}
