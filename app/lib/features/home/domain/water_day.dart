/// How much water he has drunk today, as the server counts it.
class WaterDay {
  const WaterDay({required this.day, required this.cups, required this.goal});

  /// The server's calendar day, `YYYY-MM-DD`, on Cairo time.
  final String day;
  final int cups;
  final int goal;

  bool get reached => cups >= goal;

  static WaterDay fromJson(Object? raw) {
    final map = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final cups = map['cups'];
    final goal = map['goal'];
    return WaterDay(
      day: map['day'] as String? ?? '',
      cups: cups is num ? cups.toInt() : 0,
      goal: goal is num ? goal.toInt() : 8,
    );
  }

  WaterDay withCups(int value) => WaterDay(day: day, cups: value, goal: goal);
}
