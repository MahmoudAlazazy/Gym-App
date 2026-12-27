import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/presentation/plan_selection.dart';

MembershipPlan _plan(int months) => MembershipPlan(
      id: 'p$months',
      coachId: 'c1',
      name: '$months month',
      priceMinor: 1000 * months,
      intervalMonths: months,
    );

void main() {
  final plans = [_plan(1), _plan(6), _plan(3)];

  test('the longest interval is the one marked', () {
    expect(longestPlanIndex(plans), 1);
  });

  test('an empty list marks nothing and does not throw', () {
    expect(longestPlanIndex(const []), 0);
  });

  test('the tier he holds wins over the longest', () {
    expect(heldTierIndex(plans, 1), 0);
  });

  test('no membership, no held tier', () {
    expect(heldTierIndex(plans, null), isNull);
  });

  test('a tier the coach no longer sells marks nothing', () {
    expect(heldTierIndex(plans, 12), isNull);
  });
}
