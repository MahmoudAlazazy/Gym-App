import '../../../core/error/app_exception.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../memberships/domain/entities/membership_plan.dart';

/// The three short strings the coach's page builds: how long a tier runs for,
/// why the price list could not be read, and the sessions-per-week number.
///
/// They were private methods on a 28KB screen, so the only way to check that a
/// whole week prints as "4" and an ended session is not reported as a
/// connection problem was to pump the whole page.

/// "Monthly", or "3 months": the interval a tier is sold on.
String planPeriod(AppLocalizations l, MembershipPlan plan) =>
    plan.isMonthly ? l.periodMonthly : l.periodMonths(plan.intervalMonths);

/// Why the coach's tiers are not on the page. An ended session is not a
/// connection problem, and the two need different words.
String plansFailureText(AppLocalizations l, Object? error) =>
    error is AppException && error.isSessionExpired
        ? l.plansSessionExpired
        : l.plansFailed;

/// 4.0 -> "4", 2.5 -> "2.5": a whole week reads as a whole number.
String perWeekLabel(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(1);
