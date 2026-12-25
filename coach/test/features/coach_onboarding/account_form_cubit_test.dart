import 'package:fit_club_coach/features/coach_onboarding/presentation/account_form_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens empty, with the password hidden', () async {
    final cubit = AccountFormCubit();
    expect(cubit.state.email, '');
    expect(cubit.state.password, '');
    expect(cubit.state.obscure, isTrue);
    expect(cubit.state.ready, isFalse);
    await cubit.close();
  });

  test('the pair is ready when the address has an @ and the password is six long', () async {
    final cubit = AccountFormCubit()..setEmail('coach@fit.club');
    expect(cubit.state.ready, isFalse);
    cubit.setPassword('secret');
    expect(cubit.state.ready, isTrue);
    cubit.setPassword('short');
    expect(cubit.state.ready, isFalse);
    await cubit.close();
  });

  test('the eye shows and hides the password', () async {
    final cubit = AccountFormCubit();
    cubit.toggleObscure();
    expect(cubit.state.obscure, isFalse);
    cubit.toggleObscure();
    expect(cubit.state.obscure, isTrue);
    await cubit.close();
  });
}
