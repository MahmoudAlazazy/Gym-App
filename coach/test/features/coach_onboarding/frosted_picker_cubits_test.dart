import 'package:fit_club_coach/features/coach_onboarding/presentation/frosted_picker_cubits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the calendar opens on the month it was given, that day picked', () async {
    final cubit = FrostedDateCubit(DateTime(1996, 4, 17, 15, 30));
    expect(cubit.state.selected, DateTime(1996, 4, 17));
    expect(cubit.state.month, DateTime(1996, 4));
    await cubit.close();
  });

  test('the arrows move a month or a year without moving the picked day', () async {
    final cubit = FrostedDateCubit(DateTime(1996, 4, 17));
    cubit.shift(1);
    expect(cubit.state.month, DateTime(1996, 5));
    cubit.shift(-13);
    expect(cubit.state.month, DateTime(1995, 4));
    expect(cubit.state.selected, DateTime(1996, 4, 17));
    await cubit.close();
  });

  test('a day tapped becomes the picked one', () async {
    final cubit = FrostedDateCubit(DateTime(1996, 4, 17));
    cubit.select(DateTime(1996, 4, 3));
    expect(cubit.state.selected, DateTime(1996, 4, 3));
    await cubit.close();
  });

  test('the country search matches on the trimmed lower-case word', () async {
    final cubit = CountrySearchCubit();
    expect(cubit.state.needle, '');
    cubit.search('  Egypt ');
    expect(cubit.state.needle, 'egypt');
    await cubit.close();
  });
}
