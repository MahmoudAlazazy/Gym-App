import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Two families only:
///   Barlow Condensed 700/800 (italic for the big screen titles)
///   Inter 400/500/600/700 for everything else.
abstract final class AppTypography {
  static const String display = 'BarlowCondensed';
  static const String body = 'Inter';

  /// "COACHES", "YOUR PLAN", "PUSH DAY"
  static const TextStyle screenTitle = TextStyle(
    fontFamily: display,
    fontFamilyFallback: <String>['Cairo'],
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w800,
    fontSize: 35,
    height: 0.9,
    letterSpacing: 0.2,
    color: AppColors.textPrimary,
  );

  /// The same face, upright, for "MEAL CHECK-IN".
  static const TextStyle screenTitleUpright = TextStyle(
    fontFamily: display,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w800,
    fontSize: 24,
    letterSpacing: 0.4,
    color: AppColors.textPrimary,
  );

  /// "PICK YOUR COACH", two lines, second line in red.
  static const TextStyle heroTitle = TextStyle(
    fontFamily: display,
    fontFamilyFallback: <String>['Cairo'],
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w800,
    fontSize: 46,
    height: 0.92,
    letterSpacing: 0.3,
    color: AppColors.textPrimary,
  );

  static const TextStyle title = TextStyle(
    fontFamily: body,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w700,
    fontSize: 17,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: body,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w700,
    fontSize: 16.5,
    color: AppColors.textPrimary,
  );

  static const TextStyle subtitle = TextStyle(
    fontFamily: body,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w400,
    fontSize: 13,
    color: AppColors.textSecondary,
  );

  static const TextStyle bodyText = TextStyle(
    fontFamily: body,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w400,
    fontSize: 13.5,
    height: 1.55,
    color: Color(0xFFEDEDED),
  );

  static const TextStyle label = TextStyle(
    fontFamily: body,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w500,
    fontSize: 14,
    color: Color(0xFFE8E8E8),
  );

  static const TextStyle button = TextStyle(
    fontFamily: body,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w700,
    fontSize: 16.5,
    color: AppColors.textPrimary,
  );

  static const TextStyle stat = TextStyle(
    fontFamily: body,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w700,
    fontSize: 19,
    color: AppColors.textPrimary,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: body,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w400,
    fontSize: 11,
    color: AppColors.textSecondary,
  );

  static const TextStyle navLabel = TextStyle(
    fontFamily: body,
    fontFamilyFallback: <String>['Cairo'],
    fontWeight: FontWeight.w500,
    fontSize: 10,
  );

  /// Arabic display: the Latin display face is italic and tightly leaded, which
  /// Arabic cannot take (it slants and clips the ascenders). Same weight, a size
  /// that suits Cairo, upright, with the line height Arabic needs.
  static TextStyle screenTitleFor(TextDirection direction) {
    if (direction == TextDirection.rtl) {
      return const TextStyle(
        fontFamily: 'Cairo',
        fontWeight: FontWeight.w800,
        fontSize: 30,
        height: 1.35,
        color: AppColors.textPrimary,
      );
    }
    return screenTitle;
  }
}
