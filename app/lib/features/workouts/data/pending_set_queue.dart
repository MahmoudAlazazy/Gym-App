import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One set the client ticked, waiting to reach the server.
///
/// The identity of a set is the three fields the server keys it by: the
/// assignment, the exercise inside it, and the set number. Sending the same set
/// twice is not an error, it is the same set.
class PendingSet {
  const PendingSet({
    required this.assignmentId,
    required this.exerciseId,
    required this.setNumber,
    this.reps,
    this.weightKg,
  });

  final String assignmentId;
  final String exerciseId;
  final int setNumber;
  final int? reps;
  final double? weightKg;

  String get key => '$assignmentId|$exerciseId|$setNumber';

  Map<String, dynamic> toJson() => {
        'assignment_id': assignmentId,
        'exercise_id': exerciseId,
        'set_number': setNumber,
        if (reps != null) 'reps': reps,
        if (weightKg != null) 'weight_kg': weightKg,
      };

  static PendingSet? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final assignment = raw['assignment_id'];
    final exercise = raw['exercise_id'];
    final setNumber = raw['set_number'];
    if (assignment is! String || exercise is! String || setNumber is! int) {
      return null;
    }
    final reps = raw['reps'];
    final weight = raw['weight_kg'];
    return PendingSet(
      assignmentId: assignment,
      exerciseId: exercise,
      setNumber: setNumber,
      reps: reps is int ? reps : null,
      weightKg: weight is num ? weight.toDouble() : null,
    );
  }
}

/// The sets that were ticked while the server was not reachable.
///
/// A set is written the moment it is ticked, and the phone is in a gym: the
/// connection drops, the request fails, and before this the set was gone with a
/// SnackBar. The queue keeps it on the device until it is accepted, and the API
/// now treats a repeat write of the same set as an update, so a retry that
/// arrives after a slow success cannot double the row.
///
/// The queue lives in preferences next to the other device state, under one key,
/// as a JSON list, so it survives the app being closed mid-session.
class PendingSetQueue {
  PendingSetQueue({Future<SharedPreferences> Function()? preferences})
      : _preferences = preferences ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _preferences;

  static const String key = 'fitclub.pending_sets';

  Future<List<PendingSet>> read() async {
    final prefs = await _preferences();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .map(PendingSet.fromJson)
        .whereType<PendingSet>()
        .toList(growable: false);
  }

  Future<void> _write(List<PendingSet> sets) async {
    final prefs = await _preferences();
    if (sets.isEmpty) {
      await prefs.remove(key);
      return;
    }
    await prefs.setString(
        key, jsonEncode(sets.map((s) => s.toJson()).toList()));
  }

  /// Adds a set, or replaces the queued copy of the same set.
  Future<void> add(PendingSet set) async {
    final sets = [...await read()];
    final index = sets.indexWhere((s) => s.key == set.key);
    if (index >= 0) {
      sets[index] = set;
    } else {
      sets.add(set);
    }
    await _write(sets);
  }

  Future<void> remove(String setKey) async {
    final sets = (await read()).where((s) => s.key != setKey).toList();
    await _write(sets);
  }

  /// Sends what is waiting, oldest first, and keeps whatever the server does
  /// not accept. Returns how many sets made it.
  ///
  /// [send] throws when a write fails; that set stays in the queue and the loop
  /// stops, because the usual reason is that the connection is still down.
  Future<int> flush(Future<void> Function(PendingSet set) send) async {
    final pending = await read();
    if (pending.isEmpty) return 0;
    var sent = 0;
    for (final set in pending) {
      try {
        await send(set);
      } catch (_) {
        break;
      }
      await remove(set.key);
      sent++;
    }
    return sent;
  }
}
