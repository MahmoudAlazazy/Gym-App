import 'package:flutter/material.dart';

import '../../../../features/meals/domain/entities/meal_entry.dart';
import '../../../../features/meals/domain/entities/nutrition_target.dart';
import '../../../../features/meals/domain/usecases/meal_usecases.dart';
import '../../../../features/meals/presentation/screens/meal_log_screen.dart';

/// The meals screen with the day it is showing loaded from the API.
///
/// The screen itself takes the day, its entries and the target as arguments and
/// knows nothing about where they come from, which is what lets this host feed
/// it without the screen file changing. No loader means demo mode: the screen
/// shows its own empty day, exactly as before.
class MealLogHost extends StatefulWidget {
  const MealLogHost({
    super.key,
    required this.load,
    this.onAddEntry,
    this.onAddPhoto,
  });

  final LoadMealDay? load;
  final void Function(MealSlot slot)? onAddEntry;
  final void Function(MealSlot slot)? onAddPhoto;

  @override
  State<MealLogHost> createState() => _MealLogHostState();
}

class _MealLogHostState extends State<MealLogHost> {
  final DateTime _day = DateTime.now();
  List<MealEntry> _entries = const [];
  NutritionTarget? _target;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final load = widget.load;
    if (load == null) return;
    try {
      final result = await load(_day);
      if (!mounted) return;
      setState(() {
        _entries = result.entries;
        _target = result.target;
      });
    } catch (_) {
      // The screen says what it can with what it has; a failed read is not
      // turned into a fake meal.
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return MealLogScreen(
      day: _day,
      entries: _entries,
      target: _target,
      onAddEntry: widget.onAddEntry,
      onAddPhoto: widget.onAddPhoto,
    );
  }
}
