import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/membership_plan.dart';

/// The plans his coach sells, and the membership he already holds.
///
/// Two reads: his own active subscription (which names the coach), then that
/// coach's active plans. A client with no subscription sees the plans of the
/// coach he is subscribed to, and nothing else: there is no public price list,
/// because a plan belongs to a coach.
class MembershipRemoteDataSource {
  const MembershipRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<MembershipOffers> load() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('No signed-in user; memberships need one.');
    }

    final List<Map<String, dynamic>> subs = await _client
        .from('subscriptions')
        .select('coach_id, status, current_period_end, receipt_path, '
            'plans(name, price_cents, interval_months)')
        .eq('client_id', userId)
        .inFilter('status', ['active', 'past_due']).limit(1);

    // A receipt he already sent and nobody has reviewed. Read separately, so a
    // pending row can never be mistaken for a membership.
    final List<Map<String, dynamic>> pendingRows = await _client
        .from('subscriptions')
        .select(
            'status, receipt_path, plans(name, price_cents, interval_months)')
        .eq('client_id', userId)
        .eq('status', 'pending')
        .limit(1);
    ActiveMembership? pending;
    if (pendingRows.isNotEmpty) {
      final row = pendingRows.first;
      final plan = row['plans'];
      pending = ActiveMembership(
        planName: plan is Map<String, dynamic>
            ? plan['name'] as String? ?? 'Membership'
            : 'Membership',
        priceMinor: plan is Map<String, dynamic>
            ? (plan['price_cents'] as num?)?.toInt() ?? 0
            : 0,
        intervalMonths: plan is Map<String, dynamic>
            ? (plan['interval_months'] as num?)?.toInt() ?? 1
            : 1,
        status: 'pending',
        receiptPath: row['receipt_path'] as String?,
      );
    }

    String? coachId;
    ActiveMembership? active;
    if (subs.isNotEmpty) {
      coachId = subs.first['coach_id'] as String?;
      final plan = subs.first['plans'];
      if (plan is Map<String, dynamic>) {
        active = ActiveMembership(
          planName: plan['name'] as String? ?? 'Membership',
          priceMinor: (plan['price_cents'] as num?)?.toInt() ?? 0,
          intervalMonths: (plan['interval_months'] as num?)?.toInt() ?? 1,
          status: subs.first['status'] as String? ?? 'active',
          receiptPath: subs.first['receipt_path'] as String?,
          renewsOn: subs.first['current_period_end'] == null
              ? null
              : DateTime.parse(subs.first['current_period_end'] as String)
                  .toLocal(),
        );
      }
    }

    // With no subscription yet, the coach is the one he was last assigned by.
    if (coachId == null) {
      final List<Map<String, dynamic>> assigned = await _client
          .from('workout_assignments')
          .select('coach_id')
          .eq('client_id', userId)
          .order('created_at', ascending: false)
          .limit(1);
      if (assigned.isNotEmpty) coachId = assigned.first['coach_id'] as String?;
    }
    if (coachId == null) {
      return MembershipOffers(plans: const [], pending: pending);
    }

    final results = await Future.wait<Object?>([
      _plans(coachId),
      _coachName(coachId),
    ]);
    final plans = results[0] as List<MembershipPlan>;
    final coachName = results[1] as String?;

    return MembershipOffers(
      plans: plans,
      coachName: coachName,
      active: active == null ? null : _withCoach(active, coachName),
      pending: pending == null ? null : _withCoach(pending, coachName),
    );
  }

  ActiveMembership _withCoach(ActiveMembership active, String? coachName) =>
      ActiveMembership(
        planName: active.planName,
        priceMinor: active.priceMinor,
        intervalMonths: active.intervalMonths,
        status: active.status,
        renewsOn: active.renewsOn,
        coachName: coachName,
        receiptPath: active.receiptPath,
      );

  Future<List<MembershipPlan>> _plans(String coachId) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('plans')
        .select('id, name, description, price_cents, interval_months, '
            'sessions_per_month, features')
        .eq('coach_id', coachId)
        .eq('is_active', true)
        .order('sort_order');
    return [
      for (final row in rows)
        MembershipPlan(
          id: row['id'] as String,
          coachId: coachId,
          name: row['name'] as String,
          description: row['description'] as String?,
          priceMinor: (row['price_cents'] as num?)?.toInt() ?? 0,
          intervalMonths: (row['interval_months'] as num?)?.toInt() ?? 1,
          sessionsPerMonth: (row['sessions_per_month'] as num?)?.toInt(),
          features: [
            for (final f in row['features'] as List<dynamic>? ?? const [])
              f.toString(),
          ],
          nameAr: row['name_ar'] as String?,
          featuresAr: [
            for (final f in row['features_ar'] as List<dynamic>? ?? const [])
              f.toString(),
          ],
        ),
    ];
  }

  Future<String?> _coachName(String coachId) async {
    try {
      final List<Map<String, dynamic>> rows = await _client
          .from('coaches')
          .select('display_name')
          .eq('id', coachId)
          .limit(1);
      if (rows.isEmpty) return null;
      return rows.first['display_name'] as String?;
    } on PostgrestException catch (e) {
      if (e.code == '42703') return null; // column not added yet
      rethrow;
    }
  }

  /// Stores the transfer receipt in the private `receipts` bucket and returns its
  /// path. The first folder is the client id, which is what the bucket policy
  /// checks, so a path cannot be forged for someone else.
  /// Cancelling is the API's: the Supabase build has no such call, and saying so
  /// is better than a screen that pretends the membership ended.
  Future<void> cancel(String id) async {
    throw UnsupportedError('Cancelling a membership needs the FIT CLUB API.');
  }

  Future<String> uploadReceipt({
    required Uint8List bytes,
    required String extension,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('No signed-in user; a receipt needs one.');
    }
    final safeExt =
        extension.toLowerCase() == 'pdf' ? 'pdf' : extension.toLowerCase();
    final path = '$userId/${DateTime.now().microsecondsSinceEpoch}.$safeExt';
    await _client.storage.from('receipts').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: _contentType(safeExt)),
        );
    return path;
  }

  /// The pending row. status is 'pending' and nothing else: the client cannot
  /// activate himself, and reviewed_at stays null until a reviewer acts.
  Future<void> submit(
      {required MembershipPlan plan, required String receiptPath}) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('No signed-in user; a subscription needs one.');
    }
    await _client.from('subscriptions').insert({
      'client_id': userId,
      'coach_id': plan.coachId,
      'plan_id': plan.id,
      'status': 'pending',
      'receipt_path': receiptPath,
      'receipt_uploaded_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  static String _contentType(String extension) => switch (extension) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
}
