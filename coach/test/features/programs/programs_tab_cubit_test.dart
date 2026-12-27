import 'package:fit_club_coach/features/programs/presentation/programs_tab_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens on the programmes, or on the list it was asked for', () async {
    final cubit = ProgramsTabCubit();
    expect(cubit.state.index, 0);
    final sessions = ProgramsTabCubit(initialIndex: 1);
    expect(sessions.state.index, 1);
    await cubit.close();
    await sessions.close();
  });

  test('the two pills switch one list for the other', () async {
    final cubit = ProgramsTabCubit()..showSessions();
    expect(cubit.state.index, 1);
    cubit.showPrograms();
    expect(cubit.state.index, 0);
    await cubit.close();
  });
}
