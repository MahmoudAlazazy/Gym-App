import 'package:fit_club_coach/features/memberships/presentation/plan_editor_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a new plan opens with nothing filled and one month', () async {
    final cubit = PlanFormCubit();
    expect(cubit.state.name, '');
    expect(cubit.state.price, '');
    expect(cubit.state.interval, 1);
    expect(cubit.state.retired, isFalse);
    expect(cubit.canSave(busy: false), isFalse);
    await cubit.close();
  });

  test('a plan needs a name of two letters and a price that reads as a number', () async {
    final cubit = PlanFormCubit();
    cubit.setName('P');
    cubit.setPrice('500');
    expect(cubit.canSave(busy: false), isFalse);
    cubit.setName('Pro');
    expect(cubit.canSave(busy: false), isTrue);
    cubit.setPrice('five hundred');
    expect(cubit.canSave(busy: false), isFalse);
    await cubit.close();
  });

  test('a free plan is a real plan', () async {
    final cubit = PlanFormCubit(name: 'Trial', price: '0');
    expect(cubit.canSave(busy: false), isTrue);
    await cubit.close();
  });

  test('nothing can be saved while the server is busy or the plan is retiring', () async {
    final cubit = PlanFormCubit(name: 'Pro', price: '500');
    expect(cubit.canSave(busy: true), isFalse);
    cubit.retiring(true);
    expect(cubit.canSave(busy: false), isFalse);
    cubit.retiring(false);
    expect(cubit.canSave(busy: false), isTrue);
    await cubit.close();
  });

  test('the length chips move the interval', () async {
    final cubit = PlanFormCubit();
    cubit.setInterval(6);
    expect(cubit.state.interval, 6);
    await cubit.close();
  });
}
