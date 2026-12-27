import 'package:fit_club_coach/core/ui/widgets/forward_arrow.dart';
import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';

/// One input, in the shape his registration screen uses: dark rounded box, a
/// leading icon, the label inside, a red asterisk when the field is required.
class CoachField extends StatelessWidget {
  const CoachField({
    super.key,
    required this.icon,
    required this.label,
    this.controller,
    this.hint,
    this.required = true,
    this.keyboard,
    this.lines = 1,
    this.trailing,
    this.onTap,
    this.onChanged,
    this.readOnly = false,
    this.obscure = false,
  });

  final IconData icon;
  final String label;
  final TextEditingController? controller;
  final String? hint;
  final bool required;
  final TextInputType? keyboard;
  final int lines;
  final Widget? trailing;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The label sits above the box, the way his reference lays it out, so
          // a filled field still says what it is and a required one keeps its
          // asterisk in view.
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 2, bottom: 4),
            child: Text.rich(
              _labelSpan(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                  fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ),
          Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceSunken,
          borderRadius: radius,
          border: Border.all(color: AppColors.surfaceRaised),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: controller == null
                  ? _inside(context)
                  : ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controller!,
                      builder: (context, value, _) => Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [
                          if (value.text.isEmpty)
                            IgnorePointer(child: _inside(context)),
                          TextField(
                            controller: controller,
                            keyboardType: keyboard,
                            maxLines: obscure ? 1 : lines,
                            obscureText: obscure,
                            enableSuggestions: !obscure,
                            autocorrect: !obscure,
                            readOnly: readOnly,
                            onTap: onTap,
                            onChanged: onChanged,
                            cursorColor: AppColors.red,
                            style: AppTypography.bodyText.copyWith(
                                fontSize: 14, height: lines > 1 ? 1.4 : 1.2),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 12),
                              border: InputBorder.none,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
          ),
        ],
      ),
    );
  }

  /// What sits inside the box before anything is typed: his hint when there is
  /// one, and otherwise nothing, because the label now lives above.
  Widget _inside(BuildContext context) => Text(
        hint ?? '',
        maxLines: lines,
        style: AppTypography.bodyText.copyWith(
            fontSize: 13.5, color: AppColors.textSubtle),
      );

  TextSpan _labelSpan(BuildContext context) => TextSpan(
        text: label,
        children: [
          if (required)
            const TextSpan(text: ' *', style: TextStyle(color: AppColors.red)),
        ],
      );
}

/// A filled value with a leading icon, for the fields that open a picker rather
/// than a keyboard.
class CoachPickerField extends StatelessWidget {
  const CoachPickerField({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.trailingIcon = Icons.keyboard_arrow_down,
    this.required = true,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;
  final IconData trailingIcon;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final filled = value != null && value!.isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 2, bottom: 4),
            child: Text.rich(
              TextSpan(text: label, children: [
                if (required)
                  const TextSpan(text: ' *', style: TextStyle(color: AppColors.red)),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                  fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ),
          Container(
        height: 46,
        padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
        decoration: BoxDecoration(
          color: AppColors.surfaceSunken,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.surfaceRaised),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                filled ? value! : '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyText.copyWith(
                  fontSize: 13.5,
                  color: filled ? AppColors.textPrimary : AppColors.textSubtle,
                ),
              ),
            ),
            Icon(trailingIcon, size: 18, color: AppColors.textMuted),
          ],
        ),
          ),
        ],
      ),
    );
  }
}

/// The red pill his screens end on. `circleArrow` matches the intro screen, the
/// plain arrow matches registration and success.
class CoachPillButton extends StatelessWidget {
  const CoachPillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.circleArrow = false,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool circleArrow;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF3A1216),
          disabledForegroundColor: AppColors.textSubtle,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(label, style: AppTypography.button.copyWith(fontSize: 15.5)),
            Align(
              // The arrow sits at the end of the reading direction: the right
              // edge in English, the left edge in Arabic.
              alignment: AlignmentDirectional.centerEnd,
              child: circleArrow
                  ? Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                      child: ForwardArrow(
                          size: 17, color: enabled ? AppColors.red : AppColors.textSubtle),
                    )
                  : ForwardArrow(
                      size: 18,
                      color: enabled ? Colors.white : AppColors.textSubtle),
            ),
          ],
        ),
      ),
    );
  }
}
