/// The voice note's length as a clock: 07:05, not "425 seconds".
///
/// It lived at the bottom of the chat bubble, so the screen kept a second copy
/// of the same padding to draw the recorder's own counter. One function, used
/// by both.
String chatClockText(int seconds) {
  final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$rest';
}
