/// One client's membership as the coach sees it.
///
/// The club takes the transfer and reviews the receipt; the coach sees who
/// holds what and what it pays him, which is the part that is his.
class CoachSubscription {
  const CoachSubscription({
    required this.id,
    required this.clientName,
    this.clientEmail,
    this.planName,
    required this.status,
    this.startedAt,
    this.currentPeriodEnd,
    this.priceCents,
    this.currency = 'EGP',
  });

  final String id;
  final String clientName;
  final String? clientEmail;
  final String? planName;
  final String status;
  final DateTime? startedAt;
  final DateTime? currentPeriodEnd;
  final int? priceCents;
  final String currency;

  bool get isActive => status == 'active';
}

/// What the coach earned this month, after the club's commission.
class CoachEarnings {
  const CoachEarnings({
    this.commissionPercent = 0,
    this.currency = 'EGP',
    this.grossCents = 0,
    this.commissionCents = 0,
    this.netCents = 0,
    this.payments = 0,
  });

  final double commissionPercent;
  final String currency;
  final int grossCents;
  final int commissionCents;
  final int netCents;
  final int payments;
}
