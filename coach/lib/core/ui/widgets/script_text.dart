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

  /// Wraps every non-Arabic run in a Unicode isolate, so a number, a unit, a
  /// price or an English word keeps its own order inside an Arabic line.
  ///
  /// Without this the paragraph direction reaches into the run: "45 min • 4
  /// exercises" comes out as "min • 4 exercises 45", and "7.8 t" as "t 7.8".
  /// The isolate is invisible and belongs to the string, not to the widget, so
  /// the same text is correct wherever it is drawn.
  static String isolateRuns(String value) {
    if (value.isEmpty) return value;
    final buffer = StringBuffer();
    var last = 0;
    for (final match in _nonArabic.allMatches(value)) {
      buffer.write(value.substring(last, match.start));
      final span = match[0]!;
      // Separators and spaces stay outside the isolate, so a line reads
      // "16 ست · 4.1 t" and not "16 ست · 4.1 t" with the dot dragged inside.
      final core = span.replaceAll(_edgeSeparators, ' ').trim();
      if (core.isEmpty) {
        buffer.write(span);
      } else {
        final lead = span.indexOf(core);
        buffer
          ..write(span.substring(0, lead))
          ..write('\u2066$core\u2069')
          ..write(span.substring(lead + core.length));
      }
      last = match.end;
    }
    buffer.write(value.substring(last));
    return buffer.toString();
  }

  /// Everything that is not an Arabic letter. Spaces and punctuation around a
  /// run travel with it, so a phrase is isolated as one piece.
  static final RegExp _nonArabic = RegExp(r'[^\u0600-\u06FF]+');

  /// Punctuation that belongs to the line rather than to the run it sits next
  /// to, trimmed off both ends of a span before it is isolated.
  static final RegExp _edgeSeparators = RegExp(r'^[\s·•\-–—/|:,،]+|[\s·•\-–—/|:,،]+$');

  /// Arabic is set in the app's Arabic face. The Latin face has no Arabic
  /// glyphs, and a fallback font draws them with the wrong joins.
  static TextStyle? arabicFace(TextStyle? style) {
    if (style == null) return const TextStyle(fontFamily: 'Cairo');
    if (style.fontFamily != null && style.fontFamily != 'Inter') return style;
    return style.copyWith(fontFamily: 'Cairo');
  }

  @override
  Widget build(BuildContext context) {
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
    if (isLatin(text)) {
      // A Latin string is laid out left to right even in an Arabic screen.
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Text(
          text,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          softWrap: softWrap,
        ),
      );
    }
    if (!hasArabic) {
      return Text(
        text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
      );
    }
    // Arabic, alone or mixed: every non-Arabic run inside it is isolated, so a
    // number, a unit or an English word keeps its own order.
    final isolated = Text(
      isolateRuns(text),
      style: arabicFace(style),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
    if (isArabic(text)) {
      return Directionality(textDirection: TextDirection.rtl, child: isolated);
    }
    return isolated;
  }
}
