import 'dart:typed_data';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/membership_plan.dart';
import '../../../../core/network/mime_type.dart';
import 'membership_remote_data_source.dart';

/// Membership through the FIT CLUB API.
///
/// The subscription read already names the coach and his plan, so the offers are
/// one more call: that coach's active plans. A client with nothing yet has no
/// coach to price, and the API is not asked for a public price list because a
/// plan belongs to a coach.
class ApiMembershipDataSource implements MembershipRemoteDataSource {
  const ApiMembershipDataSource(this._api);

  final ApiClient _api;

  int _int(Object? v, [int fallback = 0]) => v is num
      ? v.toInt()
      : (v is String ? int.tryParse(v) ?? fallback : fallback);

  DateTime? _date(Object? raw) {
    final text = raw as String?;
    if (text == null || text.isEmpty) return null;
    return DateTime.tryParse(text)?.toLocal();
  }

  ActiveMembership _membership(Map<String, dynamic> row) => ActiveMembership(
        id: row['id'] as String?,
        coachId: row['coach_id'] as String?,
        planName: row['plan_name'] as String? ?? 'Membership',
        priceMinor: _int(row['price_cents']),
        intervalMonths: _int(row['interval_months'], 1),
        status: row['status'] as String? ?? 'pending',
        renewsOn: _date(row['current_period_end']),
        coachName: row['coach_name'] as String?,
        receiptPath: row['receipt_url'] as String?,
      );

  @override
  Future<MembershipOffers> load() async {
    final data = await _api.get('/api/v1/client/subscriptions');
    final rows = data is Map<String, dynamic>
        ? (data['items'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList()
        : <Map<String, dynamic>>[];

    Map<String, dynamic>? activeRow;
    Map<String, dynamic>? pendingRow;
    for (final row in rows) {
      final status = row['status'] as String?;
      if (status == 'active' || status == 'past_due') {
        activeRow ??= row;
      } else if (status == 'pending') {
        pendingRow ??= row;
      }
    }

    final active = activeRow == null ? null : _membership(activeRow);
    final pending = pendingRow == null ? null : _membership(pendingRow);
    final coachId = (activeRow ?? pendingRow)?['coach_id'] as String?;
    final coachName = (activeRow ?? pendingRow)?['coach_name'] as String?;
    if (coachId == null) {
      return MembershipOffers(plans: const [], pending: pending);
    }

    final planData = await _api.get('/api/v1/client/coaches/$coachId/plans');
    final planRows = planData is Map<String, dynamic>
        ? (planData['items'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList()
        : <Map<String, dynamic>>[];
    return MembershipOffers(
      plans: [
        for (final row in planRows)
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
      ],
      coachName: coachName,
      coachAvatarUrl: (activeRow ?? pendingRow)?['coach_avatar_url'] as String?,
      active: active,
      pending: pending,
    );
  }

  /// POST /client/subscriptions/:id/cancel. The server ends the membership now
  /// and answers with the row it closed.
  @override
  Future<void> cancel(String id) async {
    await _api.post('/api/v1/client/subscriptions/$id/cancel');
  }

  @override
  Future<void> submit(
      {required MembershipPlan plan, required String receiptPath}) async {
    await _api.post('/api/v1/client/subscriptions', body: {
      'plan_id': plan.id,
      'receipt_url': receiptPath,
    });
  }

  @override
  Future<String> uploadReceipt(
      {required Uint8List bytes, required String extension}) async {
    final data = await _api.uploadFile('/api/v1/uploads',
        bytes: bytes,
        filename: 'receipt.$extension',
        contentType: mimeForExtension(extension));
    final url = data is Map<String, dynamic> ? data['url'] as String? : null;
    if (url == null) throw StateError('the upload returned no URL');
    return url;
  }
}
