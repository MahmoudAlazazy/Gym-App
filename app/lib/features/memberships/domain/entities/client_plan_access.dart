import '../../../../core/utils/formatters.dart';

/// What a client with no coach may do right now, and what he can buy.
///
/// The API decides both: it starts the trial, it knows when it ends, and it
/// sells the platform's own plans. This file only carries what it said, so the
/// app never counts a trial down from a number of its own.
class ClientPlanAccess {
  const ClientPlanAccess({
    required this.hasCoach,
    required this.hasPlan,
    required this.allowed,
    required this.requiresPlan,
    required this.trialDays,
    this.trialStartedAt,
    this.trialEndsAt,
    this.daysLeft,
    this.planName,
    this.periodEndsAt,
  });

  final bool hasCoach;
  final bool hasPlan;

  /// False once the trial has ended and no plan is paid for: the club's content
  /// answers 403 plan_required until he subscribes.
  final bool allowed;
  final bool requiresPlan;
  final int trialDays;

  final String? trialStartedAt;
  final String? trialEndsAt;

  /// Whole days left in the trial, as the API counted them. Null when he never
  /// had one, because he has a coach or a plan.
  final int? daysLeft;

  final String? planName;
  final String? periodEndsAt;

  /// The banner only exists while a trial is running: a paid plan and a coach
  /// both mean there is nothing to count down.
  bool get trialRunning => !hasCoach && !hasPlan && daysLeft != null && daysLeft! > 0;

  /// "التجربة المجانية باقي لها 3 أيام", or the last day in the singular.
  String trialText(bool arabic) {
    final days = daysLeft ?? 0;
    if (arabic) {
      if (days <= 0) return 'انتهت التجربة المجانية';
      if (days == 1) return 'التجربة المجانية باقي لها يوم واحد';
      if (days == 2) return 'التجربة المجانية باقي لها يومين';
      return 'التجربة المجانية باقي لها $days أيام';
    }
    if (days <= 0) return 'Your free trial has ended';
    return days == 1 ? '1 day left in your free trial' : '$days days left in your free trial';
  }

  factory ClientPlanAccess.fromJson(Map<String, dynamic> json) {
    final access = json['access'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final trial = access['trial'] as Map<String, dynamic>?;
    final subscription = access['subscription'] as Map<String, dynamic>?;
    int asInt(Object? value, [int fallback = 0]) =>
        value is num ? value.toInt() : (value is String ? int.tryParse(value) ?? fallback : fallback);
    return ClientPlanAccess(
      hasCoach: access['hasCoach'] as bool? ?? false,
      hasPlan: access['hasPlan'] as bool? ?? false,
      allowed: access['allowed'] as bool? ?? false,
      requiresPlan: access['requiresPlan'] as bool? ?? false,
      trialDays: asInt(json['trial_days'], 14),
      trialStartedAt: trial?['startedAt'] as String?,
      trialEndsAt: trial?['endsAt'] as String?,
      daysLeft: trial == null ? null : asInt(trial['daysLeft']),
      planName: subscription?['planName'] as String?,
      periodEndsAt: subscription?['currentPeriodEnd'] as String?,
    );
  }
}

/// Where to send the money, as the admin set it. Never a constant here: a fourth
/// destination is a row he adds, and the app draws whatever it is given.
class PaymentDestination {
  const PaymentDestination({required this.kind, required this.label, required this.value});

  final String kind;
  final String label;
  final String value;

  factory PaymentDestination.fromJson(Map<String, dynamic> json) => PaymentDestination(
        kind: json['kind'] as String? ?? 'other',
        label: json['label'] as String? ?? '',
        value: json['value'] as String? ?? '',
      );
}

/// One plan the platform sells, priced in piastres like every other price.
class ClientPlan {
  const ClientPlan({
    required this.id,
    required this.name,
    required this.priceMinor,
    required this.intervalMonths,
    this.nameAr,
    this.description,
    this.features = const [],
    this.featuresAr = const [],
  });

  final String id;
  final String name;
  final int priceMinor;
  final int intervalMonths;
  final String? nameAr;
  final String? description;
  final List<String> features;
  final List<String> featuresAr;

  String nameFor(bool arabic) {
    final own = nameAr?.trim();
    return arabic && own != null && own.isNotEmpty ? own : name;
  }

  List<String> featuresFor(bool arabic) {
    final own = [
      for (final f in featuresAr)
        if (f.trim().isNotEmpty) f.trim(),
    ];
    return arabic && own.isNotEmpty ? own : features;
  }

  /// "1,350 ج.م" in Arabic, "EGP 1,350" in English: the app's own format.
  String priceTextIn(bool arabic) => Formatters.egp(priceMinor, arabic: arabic);

  factory ClientPlan.fromJson(Map<String, dynamic> json) {
    int asInt(Object? value, [int fallback = 0]) =>
        value is num ? value.toInt() : (value is String ? int.tryParse(value) ?? fallback : fallback);
    return ClientPlan(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Membership',
      priceMinor: asInt(json['price_cents']),
      intervalMonths: asInt(json['interval_months'], 1),
      nameAr: json['name_ar'] as String?,
      description: json['description'] as String?,
      features: (json['features'] as List<dynamic>? ?? const <dynamic>[]).whereType<String>().toList(),
      featuresAr: (json['features_ar'] as List<dynamic>? ?? const <dynamic>[]).whereType<String>().toList(),
    );
  }
}

/// The whole answer of GET /api/v1/client/plan.
class ClientPlanPage {
  const ClientPlanPage({required this.access, required this.plans, required this.destinations});

  final ClientPlanAccess access;
  final List<ClientPlan> plans;
  final List<PaymentDestination> destinations;

  factory ClientPlanPage.fromJson(Map<String, dynamic> json) => ClientPlanPage(
        access: ClientPlanAccess.fromJson(json),
        plans: [
          for (final row in (json['plans'] as List<dynamic>? ?? const <dynamic>[]))
            if (row is Map<String, dynamic>) ClientPlan.fromJson(row),
        ],
        destinations: [
          for (final row in (json['payment_destinations'] as List<dynamic>? ?? const <dynamic>[]))
            if (row is Map<String, dynamic>) PaymentDestination.fromJson(row),
        ],
      );
}
