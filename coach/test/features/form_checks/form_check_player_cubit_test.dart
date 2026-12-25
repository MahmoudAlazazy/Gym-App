import 'package:fit_club_coach/features/form_checks/presentation/form_check_player_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens loading, paused, with the reply it was given', () async {
    final cubit = FormCheckPlayerCubit(draft: 'push your chest up');
    expect(cubit.state.ready, isFalse);
    expect(cubit.state.failed, isFalse);
    expect(cubit.state.playing, isFalse);
    expect(cubit.state.draft, 'push your chest up');
    await cubit.close();
  });

  test('a clip that opened clears a failure from before', () async {
    final cubit = FormCheckPlayerCubit()..videoFailed();
    expect(cubit.state.failed, isTrue);
    cubit.videoReady();
    expect(cubit.state.ready, isTrue);
    expect(cubit.state.failed, isFalse);
    await cubit.close();
  });

  test('the same answer typed twice redraws once', () async {
    final cubit = FormCheckPlayerCubit();
    var emissions = 0;
    final watch = cubit.stream.listen((_) => emissions++);
    cubit.draftChanged('good');
    cubit.draftChanged('good');
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.draft, 'good');
    expect(emissions, 1);
    await watch.cancel();
    await cubit.close();
  });

  test('playing follows what the button asked for', () async {
    final cubit = FormCheckPlayerCubit()..setPlaying(true);
    expect(cubit.state.playing, isTrue);
    cubit.setPlaying(false);
    expect(cubit.state.playing, isFalse);
    await cubit.close();
  });
}
