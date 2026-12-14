import 'package:flutter/material.dart';

/// A text widget that lays a string out in the direction its own script runs,
/// not the direction of the screen around it.
///
/// In an RTL context a Latin string gets RTL punctuation rules: a trailing comma
/// jumps to the wrong side, and a mixed string reads backwards. Direction is a
/// property of the string's own script, not of the screen around it. Arabic
/// strings are left alone and inherit the ambient direction.
class ScriptText extends StatelessWidget {
  const ScriptText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  /// True when the string has Latin letters and no Arabic ones.
  static bool isLatin(String value) {
    final hasLatin = RegExp(r'[A-Za-z]').hasMatch(value);
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(value);
    return hasLatin && !hasArabic;
  }

  /// True when the string has Arabic letters and no Latin ones.
  ///
  /// The same rule in the other direction: a message an Arabic reader typed,
  /// shown in an English build, is still an Arabic paragraph and starts on the
  /// right.
  static bool isArabic(String value) {
    final hasLatin = RegExp(r'[A-Za-z]').hasMatch(value);
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(value);
    return hasArabic && !hasLatin;
  }

  @override
  Widget build(BuildContext context) {
    final child = Text(
      text,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
    if (isLatin(text)) {
      return Directionality(textDirection: TextDirection.ltr, child: child);
    }
    if (isArabic(text)) {
      return Directionality(textDirection: TextDirection.rtl, child: child);
    }
    // Mixed or neither: the screen's own direction is the honest answer.
    return child;
  }
}
