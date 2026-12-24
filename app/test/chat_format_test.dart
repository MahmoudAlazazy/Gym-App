import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/chat/presentation/chat_format.dart';

void main() {
  test('a short clip pads both sides', () {
    expect(chatClockText(5), '00:05');
  });

  test('a minute and a half reads as a clock', () {
    expect(chatClockText(90), '01:30');
  });

  test('ten minutes keep two digits', () {
    expect(chatClockText(600), '10:00');
  });

  test('an hour still reads as minutes and seconds', () {
    expect(chatClockText(3661), '61:01');
  });
}
