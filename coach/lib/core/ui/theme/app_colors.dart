import 'package:flutter/material.dart';

/// Sampled from his reference screens, not invented.
abstract final class AppColors {
  static const Color background = Color(0xFF050505);
  static const Color surface = Color(0xFF111111);
  static const Color surfaceAlt = Color(0xFF181818);
  static const Color field = Color(0xFF151515);
  static const Color sheet = Color(0xFF121212);

  static const Color red = Color(0xFFE6171F);
  static const Color redDeep = Color(0xFFC91521);
  static const Color redGlow = Color(0x38E6171F);
  static const Color green = Color(0xFF2E9E58);
  static const Color gold = Color(0xFFFFC53D);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF9C9C9E);
  static const Color textDim = Color(0xFF6E6E70);
  static const Color placeholder = Color(0xFF7C7C7E);

  static const Color hairline = Color(0x17FFFFFF); // white at 9%
  static const Color hairlineStrong = Color(0x26FFFFFF); // white at 15%
  static const Color divider = Color(0x14FFFFFF);
  static const Color navBackground = Color(0xFF0B0B0B);

  // Shades sampled from his references that were being repeated by hand in the
  // screens. Named here so a screen never carries a raw hex again.
  static const Color surfaceDeep = Color(0xFF141414);
  static const Color surfaceCard = Color(0xFF1F1F1F);
  static const Color surfaceRaised = Color(0xFF232323);
  static const Color greenBright = Color(0xFF2ECC71); // the tick on a done row
  static const Color textMuted = Color(0xFF9A9A9C);
  static const Color textSubtle = Color(0xFF8E8E90);
  static const Color border = Color(0xFF4A4A4A);
  static const Color borderSoft = Color(0xFF3A3A3A);

  // The rest of the repeated shades, named rather than retyped.
  static const Color wine = Color(0xFF1A0F10);
  static const Color wineDeep = Color(0xFF1B0C0E);
  static const Color surfaceInset = Color(0xFF161616);
  static const Color surfaceSunken = Color(0xFF101010);
  static const Color lineSoft = Color(0xFF2E2E2E);
  static const Color lineFaint = Color(0xFF2A2A2A);
  static const Color scrimStrong = Color(0xCC050505);
  static const Color scrimMedium = Color(0xB8050505);


}
