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

  /// Opens the coach's plan. It completes when that page closes, so the day
  /// under it can be read again: a meal eaten there is a row here.
  final Future<void> Function()? onOpenPlan;

  /// Opens the catalogue or the check-in for a slot, and completes when that
  /// page closes. The day is read again afterwards, because a row that was
  /// written and is not on screen reads as a save that did not happen.
  final Future<void> Function(MealSlot slot)? onAddEntry;
  final Future<void> Function(MealSlot slot)? onAddPhoto;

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

  /// The catalogue for a slot, then the day as the server now holds it.
  Future<void> _addEntry(MealSlot slot) async {
    final add = widget.onAddEntry;
    if (add == null) return;
    await add(slot);
    await _load();
  }

  /// The check-in for a slot, then the day: the row and the photo are both
  /// written by the page that closed.
  Future<void> _addPhoto(MealSlot slot) async {
    final add = widget.onAddPhoto;
    if (add == null) return;
    await add(slot);
    await _load();
  }

  /// The coach's plan, then the day and the plan again: eating a meal there is
  /// a row here.
  Future<void> _openPlan() async {
    final open = widget.onOpenPlan;
    if (open == null) return;
    await open();
    await _loadPlan();
    await _load();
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
              await _load();
            },
      onAddEntry: followPlan
          ? (_) => _openPlan()
          : (widget.onAddEntry == null ? null : _addEntry),
      onAddPhoto: widget.onAddPhoto == null ? null : _addPhoto,
      // The same read the screen opens with, so a pull shows the server's day
      // rather than the rows already on screen.
      onRefresh: widget.load == null ? null : _load,
    );
  }
}
