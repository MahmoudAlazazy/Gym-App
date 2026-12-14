import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'script_text.dart';

/// A titled card: the shape every block on the coach screens uses.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(14, 13, 14, 14),
  });

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    title!,
                    style: AppTypography.label.copyWith(
                      fontSize: 10.5,
                      letterSpacing: 1.1,
                      color: AppColors.textDim,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 11),
          ],
          child,
        ],
      ),
    );
  }
}

/// One label / value pair inside a card. A value the client left blank says so
/// instead of leaving a hole that looks like an answer.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.emptyLabel = '—',
  });

  final String label;
  final String? value;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final text = value?.trim();
    final empty = text == null || text.isEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 116,
            child: ScriptText(label,
                style: AppTypography.subtitle.copyWith(fontSize: 12)),
          ),
          Expanded(
            child: ScriptText(
              empty ? emptyLabel : text,
              style: empty
                  ? AppTypography.subtitle.copyWith(fontSize: 13, color: AppColors.textDim)
                  : AppTypography.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
