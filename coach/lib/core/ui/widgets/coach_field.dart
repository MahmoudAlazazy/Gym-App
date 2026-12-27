import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// A labelled text field. Every form on the coach side uses this, so a field
/// looks the same on the profile, the program editor and the meal editor.
class CoachField extends StatelessWidget {
  const CoachField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.suffix,
    this.onChanged,
    this.textInputAction,
    this.icon,
    this.labelInside = false,
    this.autofillHints,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;

  /// A leading glyph, used when the label sits inside the field.
  final IconData? icon;

  /// Puts the label inside the field as its placeholder, the way the client
  /// app's auth fields read: a field with a label above it is a form, and a
  /// field with the label inside it is a way in. It also removes the small
  /// label that collides in Arabic at 11 points.
  final bool labelInside;
  final TextInputType? keyboardType;
  final int maxLines;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;

  /// What the platform may fill in for this field, such as a one-time code it
  /// has seen in a mail or a message.
  final Iterable<String>? autofillHints;

  /// Applied on a paste as well as on a keystroke, so pasted text is cleaned
  /// before it reaches the controller.
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    if (labelInside) return _insideField(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(
            fontSize: 11,
            letterSpacing: 0.6,
            color: AppColors.textDim,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          onChanged: onChanged,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          inputFormatters: inputFormatters,
          style: AppTypography.label.copyWith(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffix,
          ),
        ),
      ],
    );
  }

  Widget _insideField(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceDeep,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 19, color: AppColors.textSecondary),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              maxLines: maxLines,
              onChanged: onChanged,
              textInputAction: textInputAction,
              autofillHints: autofillHints,
              inputFormatters: inputFormatters,
              style: AppTypography.label.copyWith(fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: label,
                hintStyle: AppTypography.subtitle.copyWith(
                  fontSize: 13.5,
                  color: AppColors.textDim,
                ),
                suffixIcon: suffix,
                suffixIconConstraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
