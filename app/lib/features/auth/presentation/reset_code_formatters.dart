import 'package:flutter/services.dart';

/// What the reset-code field accepts while typing and pasting.
///
/// This is a widget concern, so it lives beside the screen and not in the
/// domain: the domain keeps [normalizeResetCode], which is plain Dart and works
/// on the same code without knowing that Flutter exists.
final List<TextInputFormatter> resetCodeFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(6),
];
