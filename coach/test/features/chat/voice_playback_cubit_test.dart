import 'package:fit_club_coach/features/chat/presentation/voice_playback_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens with no length and paused', () async {
    final cubit = VoicePlaybackCubit();
    expect(cubit.state.length, isNull);
    expect(cubit.state.playing, isFalse);
    await cubit.close();
  });

  test('a length of zero is a header not read yet, not a length', () async {
    final cubit = VoicePlaybackCubit();
    cubit.lengthKnown(Duration.zero);
    expect(cubit.state.length, isNull);
    cubit.lengthKnown(const Duration(seconds: 12));
    expect(cubit.state.length, const Duration(seconds: 12));
    await cubit.close();
  });

  test('playing follows the player, and the same state redraws once', () async {
    final cubit = VoicePlaybackCubit();
    var emissions = 0;
    final watch = cubit.stream.listen((_) => emissions++);
    cubit.playingChanged(true);
    cubit.playingChanged(true);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.playing, isTrue);
    expect(emissions, 1);
    await watch.cancel();
    await cubit.close();
  });
}
