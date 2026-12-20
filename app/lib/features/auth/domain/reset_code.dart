import 'package:flutter/services.dart';

/// The six digits, the way a person actually pastes them.
///
/// A code copied out of a mail app can arrive as "540 053", "540-053" or with a
/// non-breaking space in front of it. The API compares digits, so the field keeps
/// the digits, drops everything else, and never takes more than six.
String normalizeResetCode(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.length > 6 ? digits.substring(0, 6) : digits;
}

/// What the code field accepts while typing and pasting.
///
/// The formatters run on a paste as well as on a keystroke, so a code that
/// arrives with spaces or dashes lands in the field already clean.
final List<TextInputFormatter> resetCodeFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(6),
];
