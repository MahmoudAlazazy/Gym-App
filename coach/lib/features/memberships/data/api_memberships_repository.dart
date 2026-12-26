import '../../../core/network/api_client.dart';
import '../domain/coach_plan.dart';
import '../domain/coach_subscription.dart';
import 'memberships_repository.dart';
import '../../../core/utils/json_value.dart';

/// Memberships through the FIT CLUB API. The club reviews the receipts; this
/// reads and writes only what belongs to the coach.
class ApiMembershipsRepository implements MembershipsRepository {
  ApiMembershipsRepository(this._api);

  final ApiClient _api;

  int _int(Object? v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? 0 : 0);
  int? _intOrNull(Object? v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);

  DateTime? _date(Object? raw) {
    final text = raw is String ? raw : null;
    if (text == null || text.isEmpty) return null;
    return JsonValue.date(text);
  }

  List<Map<String, dynamic>> _items(Object? data) => data is Map<String, dynamic>
      ? (data['items'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>().toList()
      : const <Map<String, dynamic>>[];

  @override
  Future<List<CoachPlan>> plans() async {
    final data = await _api.get('/api/v1/coach/plans');
    return [
      for (final row in _items(data))
        CoachPlan(
          id: row['id'] as String,
          name: row['name'] as String? ?? '',
          description: row['description'] as String?,
          priceCents: _int(row['price_cents']),
          currency: row['currency'] as String? ?? 'EGP',
          intervalMonths: _int(row['interval_months']),
          sessionsPerMonth: _intOrNull(row['sessions_per_month']),
          features: (row['features'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<String>()
              .toList(),
          isActive: row['is_active'] as bool? ?? true,
          sortOrder: _int(row['sort_order']),
          reviewStatus: row['review_status'] as String? ?? 'approved',
          reviewNote: row['review_note'] as String?,
          nameAr: row['name_ar'] as String?,
          featuresAr: (row['features_ar'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<String>()
              .toList(),
        ),
    ];
  }

  @override
  Future<void> savePlan(CoachPlanDraft draft) async {
    final body = <String, Object?>{
      'name': draft.name.trim(),
      'price_cents': draft.priceCents,
      'features': draft.features,
      if (draft.description != null && draft.description!.trim().isNotEmpty)
        'description': draft.description!.trim(),
      if (draft.sessionsPerMonth != null) 'sessions_per_month': draft.sessionsPerMonth,
      'interval_months': draft.intervalMonths,
      // The Arabic side of the same tier, so an Arabic client reads it in Arabic.
      if (draft.nameAr != null && draft.nameAr!.trim().isNotEmpty)
        'name_ar': draft.nameAr!.trim(),
      'features_ar': draft.featuresAr,
    };
    if (draft.id == null) {
      await _api.post('/api/v1/coach/plans', body: body);
      return;
    }
    await _api.patch('/api/v1/coach/plans/${draft.id}', body: body);
  }

  @override
  Future<void> retirePlan(String id) async {
    await _api.delete('/api/v1/coach/plans/$id');
  }

  @override
  Future<List<CoachSubscription>> subscriptions() async {
    final data = await _api.get('/api/v1/coach/subscriptions');
    return [
      for (final row in _items(data))
        CoachSubscription(
          id: row['id'] as String,
          clientName: row['client_name'] as String? ?? '',
          clientEmail: row['client_email'] as String?,
          planName: row['plan_name'] as String?,
          status: row['status'] as String? ?? '',
          startedAt: _date(row['started_at']),
          currentPeriodEnd: _date(row['current_period_end']),
          priceCents: _intOrNull(row['price_cents']),
          currency: row['currency'] as String? ?? 'EGP',
        ),
    ];
  }

  @override
  Future<CoachEarnings> earnings() async {
    final data = await _api.get('/api/v1/coach/earnings');
    if (data is! Map<String, dynamic>) return const CoachEarnings();
    double number(Object? v) => v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);
    return CoachEarnings(
      commissionPercent: number(data['commission_percent']),
      currency: data['currency'] as String? ?? 'EGP',
      grossCents: _int(data['gross_cents']),
      commissionCents: _int(data['commission_cents']),
      netCents: _int(data['net_cents']),
      payments: _int(data['payments']),
    );
  }
}
