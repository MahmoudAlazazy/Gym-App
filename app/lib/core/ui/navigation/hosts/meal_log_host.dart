// The meals screen with the day it is showing loaded from the API.
//
// The screen itself takes the day, its entries and the target as arguments and
// knows nothing about where they come from, which is what lets this host feed
// it without the screen file changing. No loader means demo mode: the screen
// shows its own empty day, exactly as before.

import 'package:flutter/material.dart';

import '../../../../features/meals/domain/entities/meal_entry.dart';
import '../../../../features/targets/domain/entities/nutrition_target.dart';
import '../../../../features/meals/domain/usecases/meal_usecases.dart';
import '../../../../features/nutrition/domain/nutrition_plan.dart';
import '../../../../features/meals/presentation/screens/meal_log_screen.dart';

class MealLogHost extends StatefulWidget {
  const MealLogHost({
    super.key,
    required this.load,
    this.loadPlan,
    this.onOpenPlan,
    this.onAddEntry,
    this.onAddPhoto,
    this.onSwapFood,
  });

  final LoadMealDay? load;

  /// The plan the coach sent, read from the server. When it holds meals the add
  /// button opens that plan, because a client with a coach follows what he sent
  /// rather than searching on his own; with no plan it opens the catalogue.
  final Future<NutritionPlan?> Function()? loadPlan;
  final VoidCallback? onOpenPlan;
  final void Function(MealSlot slot)? onAddEntry;
  final void Function(MealSlot slot)? onAddPhoto;

  /// Replaces one food of the plan with something he would rather eat, then
  /// re-reads the plan so the numbers on the screen are the server's.
  final Future<void> Function(PlanFood food)? onSwapFood;

  @override
  State<MealLogHost> createState() => _MealLogHostState();
}

class _MealLogHostState extends State<MealLogHost> {
  final DateTime _day = DateTime.now();
  List<MealEntry> _entries = const [];
  NutritionTarget? _target;
  NutritionPlan? _plan;

  @override
  void initState() {
    super.initState();
    _load();
    _loadPlan();
  }

  Future<void> _loadPlan() async {
    final loadPlan = widget.loadPlan;
    if (loadPlan == null) return;
    try {
      final plan = await loadPlan();
      if (mounted) setState(() => _plan = plan);
    } catch (_) {
      // No plan is the same screen as a plan that could not be read: the add
      // button falls back to the catalogue, which needs no plan to work.
    }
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
    final followPlan =
        (_plan?.meals.isNotEmpty ?? false) && widget.onOpenPlan != null;
    return MealLogScreen(
      day: _day,
      entries: _entries,
      target: _target,
      plan: _plan,
      onSwapFood: widget.onSwapFood == null
          ? null
          : (food) async {
              await widget.onSwapFood!(food);
              await _loadPlan();
            },
      onAddEntry: followPlan ? (_) => widget.onOpenPlan!() : widget.onAddEntry,
      onAddPhoto: widget.onAddPhoto,
    );
  }
}
