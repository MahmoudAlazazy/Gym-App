import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'script_text.dart';

/// A section's name with the rule that runs beside it to the end of the width.
///
/// It was a private method on the home screen. It reads the same on every
/// screen that groups a list, so it lives where the next one can use it.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ScriptText(text,
            style: AppTypography.title
                .copyWith(fontSize: 16, letterSpacing: -0.2)),
        const SizedBox(width: 14),
        const Expanded(child: Divider(color: AppColors.hairline, height: 1)),
      ],
    );
  }
}
