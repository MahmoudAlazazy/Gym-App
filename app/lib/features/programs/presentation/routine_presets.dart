import 'package:flutter/material.dart';

/// One of his eight routine tiles. A tile is not a screen of its own: it is the
/// closest real filter over the exercise catalogue we already have.
///
/// Four are exact - the catalogue stores exactly that equipment or body part.
/// Four are approximations, and the four are marked [exact] false so the app can
/// say so rather than pretend the catalogue has a travel or a home flag.
class RoutinePreset {
  const RoutinePreset(
    this.id,
    this.label,
    this.icon, {
    this.equipment,
    this.bodyPart,
    this.exact = true,
  });

  final String id;
  final String label;
  final IconData icon;
  final String? equipment;
  final String? bodyPart;

  /// False when the catalogue has no field for this tile and the filter is the
  /// nearest thing to it.
  final bool exact;
}

/// His order, from his screenshot.
const List<RoutinePreset> routinePresets = [
  RoutinePreset('travel', 'السفر', Icons.luggage_rounded,
      equipment: 'body weight', exact: false),
  RoutinePreset('home', 'في المنزل', Icons.house_rounded,
      equipment: 'body weight', exact: false),
  RoutinePreset('dumbbells', 'دبل فقط', Icons.fitness_center_rounded,
      equipment: 'dumbbell'),
  RoutinePreset('band', 'حزام مقاومة', Icons.waves_rounded, equipment: 'band'),
  RoutinePreset('gym', 'صالة رياضية', Icons.apartment_rounded,
      equipment: 'leverage machine', exact: false),
  RoutinePreset('cardio', 'كارديو وHIIT', Icons.local_fire_department_rounded,
      bodyPart: 'cardio'),
  RoutinePreset('suspension', 'أحزمة التعليق', Icons.cable_rounded,
      equipment: 'rope', exact: false),
  RoutinePreset('bodyweight', 'وزن الجسم', Icons.accessibility_new_rounded,
      equipment: 'body weight'),
];
