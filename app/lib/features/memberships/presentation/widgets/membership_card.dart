import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/membership_plan.dart';

/// One membership, drawn the same everywhere it appears: the coach profile, the
/// receipt step and its sent state.
///
/// The left half is what he is buying - the tier, its price and the period that
/// price covers - and the right half is what it includes, read from the plan
/// itself. A plan with no features shows none: nothing here is invented to fill
/// a card.
class MembershipCard extends StatelessWidget {
  const MembershipCard({
    super.key,
    required this.plan,
    required this.period,
    required this.selected,
    this.onTap,
    this.onDetails,
    this.actionLabel,
  });

  final MembershipPlan plan;

  /// "Every month", "3 months", "6 months": what the price buys.
  final String period;

  /// True for the tier he is on. It is outlined, and it carries the badge.
  final bool selected;

  /// Null on a card that is only there to be read, such as the sent state.
  final VoidCallback? onTap;

  /// The "view details" link on an unselected card. Null falls back to [onTap],
  /// so a card that only picks a tier still opens what its link promises.
  final VoidCallback? onDetails;

  /// What the link on an unselected card says. Defaults to the details wording
  /// the profile uses; the receipt step passes the wording for picking it.
  final String? actionLabel;

  IconData _iconFor(String feature) {
    final f = feature.toLowerCase();
    if (f.contains('session')) return Icons.fitness_center_rounded;
    if (f.contains('follow')) return Icons.event_repeat_rounded;
    if (f.contains('nutrition') || f.contains('meal'))
      return Icons.restaurant_rounded;
    return Icons.check_circle_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The coach writes the tier's name and features in both languages; the
    // card draws the ones this build speaks.
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF150E0F) : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: selected ? AppColors.red : AppColors.hairlineStrong,
                  width: selected ? 1.5 : 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.calendar_month_rounded,
                    size: 18,
                    color: selected ? AppColors.red : AppColors.textSecondary),
                const SizedBox(width: 10),
                SizedBox(
                  width: 134,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScriptText(plan.nameFor(arabic),
                          maxLines: 2,
                          style: AppTypography.title.copyWith(
                              fontSize: 14.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      // A price that never leaves its own box: the long tiers
                      // scale down rather than wrap.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                                plan.priceTextIn(AppLocalizations.of(context)
                                    .localeName
                                    .startsWith('ar')),
                                style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? AppColors.red
                                        : AppColors.textPrimary)),
                            const SizedBox(width: 4),
                            Text(period,
                                style: AppTypography.subtitle.copyWith(
                                    fontSize: 10.5, color: AppColors.textDim)),
                          ],
                        ),
                      ),
                      if (!selected && (onDetails ?? onTap) != null) ...[
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: onDetails ?? onTap,
                          behavior: HitTestBehavior.opaque,
                          child: Row(children: [
                            Flexible(
                              child: Text(
                                  actionLabel ?? l.membershipViewDetails,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.red)),
                            ),
                            const Icon(Icons.arrow_forward_rounded,
                                size: 12, color: AppColors.red),
                          ]),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(width: 1, height: 62, color: AppColors.hairline),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final feature in plan.featuresFor(arabic))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(_iconFor(feature),
                                  size: 12, color: AppColors.textDim),
                              const SizedBox(width: 6),
                              Expanded(
                                child: ScriptText(feature,
                                    style: AppTypography.subtitle.copyWith(
                                        fontSize: 11,
                                        height: 1.25,
                                        color: AppColors.textSecondary)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            Positioned(
              top: -9,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(20)),
                child: Text(l.membershipSelected,
                    style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }
}
