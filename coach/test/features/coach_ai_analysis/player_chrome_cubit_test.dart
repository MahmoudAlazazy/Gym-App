import 'package:fit_club_coach/features/coach_ai_analysis/presentation/player_chrome_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens on a clip that is loading, with the skeleton showing', () async {
    final cubit = PlayerChromeCubit();
    expect(cubit.state.ready, isFalse);
    expect(cubit.state.failed, isFalse);
    expect(cubit.state.overlayOn, isTrue);
    expect(cubit.state.fullscreen, isFalse);
    expect(cubit.state.speed, 1);
    expect(cubit.state.position, Duration.zero);
    expect(cubit.state.playing, isFalse);
    await cubit.close();
  });

  test('a clip that opened clears a failure from before', () async {
    final cubit = PlayerChromeCubit()..videoFailed();
    expect(cubit.state.failed, isTrue);
    cubit.videoReady();
    expect(cubit.state.ready, isTrue);
    expect(cubit.state.failed, isFalse);
    await cubit.close();
  });

  test('a frame moves the stamp, and the same frame again does not', () async {
    final cubit = PlayerChromeCubit();
    var emissions = 0;
    final watch = cubit.stream.listen((_) => emissions++);
    cubit.tick(const Duration(seconds: 3));
    cubit.tick(const Duration(seconds: 3));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.position, const Duration(seconds: 3));
    expect(emissions, 1);
    await watch.cancel();
    await cubit.close();
  });

  test('seeking moves the stamp straight away', () async {
    final cubit = PlayerChromeCubit()..seeked(const Duration(seconds: 12));
    expect(cubit.state.position, const Duration(seconds: 12));
    await cubit.close();
  });

  test('the skeleton, the full screen and the speed each switch', () async {
    final cubit = PlayerChromeCubit();
    cubit.toggleOverlay();
    expect(cubit.state.overlayOn, isFalse);
    cubit.enterFullscreen();
    expect(cubit.state.fullscreen, isTrue);
    cubit.exitFullscreen();
    expect(cubit.state.fullscreen, isFalse);
    expect(cubit.toggleSpeed(), 0.5);
    expect(cubit.state.speed, 0.5);
    expect(cubit.toggleSpeed(), 1.0);
    await cubit.close();
  });

  test('playing is what the button last asked for', () async {
    final cubit = PlayerChromeCubit()..setPlaying(true);
    expect(cubit.state.playing, isTrue);
    cubit.setPlaying(false);
    expect(cubit.state.playing, isFalse);
    await cubit.close();
  });
}
