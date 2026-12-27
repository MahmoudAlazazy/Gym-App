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

  // Eight, because the API refuses anything shorter: a form that accepts seven
  // sends the account to a 400 and shows him a server error for his own typing.
  test('the pair is ready when the address has an @ and the password is eight long', () async {
    final cubit = AccountFormCubit()..setEmail('coach@fit.club');
    expect(cubit.state.ready, isFalse);
    cubit.setPassword('secret12');
    expect(cubit.state.ready, isTrue);
    cubit.setPassword('secret1');
    expect(cubit.state.ready, isFalse, reason: 'seven is one short of what the API takes');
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
