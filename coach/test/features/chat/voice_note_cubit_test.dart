import 'package:fit_club_coach/features/chat/presentation/voice_note_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens with no note being recorded', () async {
    final cubit = VoiceNoteCubit();
    expect(cubit.state.recording, isFalse);
    expect(cubit.state.seconds, 0);
    await cubit.close();
  });

  test('starting the microphone starts the clock at zero', () async {
    final cubit = VoiceNoteCubit(tick: const Duration(milliseconds: 10));
    cubit.start();
    expect(cubit.state.recording, isTrue);
    expect(cubit.state.seconds, 0);
    await Future<void>.delayed(const Duration(milliseconds: 35));
    expect(cubit.state.seconds, greaterThan(0));
    await cubit.close();
  });

  test('sending the note returns its length and stops the clock', () async {
    final cubit = VoiceNoteCubit(tick: const Duration(milliseconds: 10));
    cubit.start();
    await Future<void>.delayed(const Duration(milliseconds: 35));
    final seconds = cubit.stop();
    expect(seconds, greaterThan(0));
    expect(cubit.state.recording, isFalse);
    expect(cubit.state.seconds, 0);
    final after = cubit.state.seconds;
    await Future<void>.delayed(const Duration(milliseconds: 35));
    expect(cubit.state.seconds, after);
    await cubit.close();
  });

  test('throwing the note away puts the clock back to zero', () async {
    final cubit = VoiceNoteCubit(tick: const Duration(milliseconds: 10));
    cubit.start();
    await Future<void>.delayed(const Duration(milliseconds: 35));
    cubit.cancel();
    expect(cubit.state.recording, isFalse);
    expect(cubit.state.seconds, 0);
    await cubit.close();
  });
}
