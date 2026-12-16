import '../../../../core/network/api_client.dart';
import '../../domain/entities/membership_plan.dart';
import '../../domain/repositories/coach_plans_source.dart';

/// One coach's memberships over the FIT CLUB API.
///
/// The API owns the rule that only an active plan is for sale, so this side does
/// not filter again; it maps what it was given and keeps the coach on every plan.
class ApiCoachPlansSource implements CoachPlansSource {
  const ApiCoachPlansSource(this._api);

  final ApiClient _api;

  int _int(Object? v, [int fallback = 0]) => v is num
      ? v.toInt()
      : (v is String ? int.tryParse(v) ?? fallback : fallback);

  @override
  Future<List<MembershipPlan>> plansFor(String coachId) async {
    final data = await _api.get('/api/v1/client/coaches/$coachId/plans');
    final rows = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList()
        : <Map<String, dynamic>>[];
    return [
      for (final row in rows)
        MembershipPlan(
          id: row['id'] as String,
          coachId: coachId,
          name: row['name'] as String? ?? 'Membership',
          priceMinor: _int(row['price_cents']),
          intervalMonths: _int(row['interval_months'], 1),
          description: row['description'] as String?,
          sessionsPerMonth: row['sessions_per_month'] == null
              ? null
              : _int(row['sessions_per_month']),
          features: (row['features'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<String>()
              .toList(),
          nameAr: row['name_ar'] as String?,
          featuresAr:
              (row['features_ar'] as List<dynamic>? ?? const <dynamic>[])
                  .whereType<String>()
                  .toList(),
        ),
    ];
  }
}
