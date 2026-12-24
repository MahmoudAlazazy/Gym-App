import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/coaches/presentation/coach_profile_text.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

MembershipPlan _plan(int months) => MembershipPlan(
      id: 'p$months',
      coachId: 'c1',
      name: 'tier',
      priceMinor: 1000,
      intervalMonths: months,
    );

void main() {
  late AppLocalizations en;
  setUpAll(() async {
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('a whole week prints without a decimal', () {
    expect(perWeekLabel(4), '4');
  });

  test('half a week keeps one decimal', () {
    expect(perWeekLabel(2.5), '2.5');
  });

  test('a monthly tier uses the monthly word', () {
    expect(planPeriod(en, _plan(1)), en.periodMonthly);
  });

  test('a longer tier names its months', () {
    expect(planPeriod(en, _plan(3)), en.periodMonths(3));
  });

  test('an ended session is not reported as a connection problem', () {
    final expired = const AppException('gone', code: 'session_expired');
    expect(plansFailureText(en, expired), en.plansSessionExpired);
    expect(plansFailureText(en, Exception('socket')), en.plansFailed);
  });
}
