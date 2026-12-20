import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/membership_plan.dart';

/// One tier as a row: its icon and name, its price beside the name, its period
/// under it, what it includes in two ticked columns, and the one action that
/// belongs to it. The tier he holds is bordered and carries the way out.
class MembershipTierCard extends StatelessWidget {
  const MembershipTierCard({
    super.key,
    required this.plan,
    required this.period,
    required this.selected,
    required this.bestValue,
    required this.held,
    required this.renewsOn,
    required this.actionLabel,
    required this.onAction,
  });

  final MembershipPlan plan;
  final String period;
  final bool selected;
  final bool bestValue;
  final bool held;
  final DateTime? renewsOn;
  final String? actionLabel;
  final VoidCallback? onAction;

  IconData get _icon {
    if (plan.intervalMonths >= 12) return Icons.diamond_outlined;
    if (plan.intervalMonths <= 1) return Icons.calendar_month_outlined;
    return Icons.workspace_premium_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The tier's name and features in the language this build speaks.
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final renews = renewsOn;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: held
              ? AppColors.red
              : selected
                  ? const Color(0x66E6171F)
                  : AppColors.hairline,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Icon(_icon,
                          size: 16,
                          color:
                              held ? AppColors.red : AppColors.textSecondary),
                    ),
                    const SizedBox(width: 9),
                    // The name owns the space the price leaves, and it wraps
                    // rather than being cut to a letter.
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(plan.nameFor(arabic),
                                    maxLines: 2,
                                    style: AppTypography.title
                                        .copyWith(fontSize: 16)),
                              ),
                              if (bestValue) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: const Color(0x29FF3B3B),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(l.bestValue,
                                      style: AppTypography.label.copyWith(
                                          fontSize: 9.5, color: AppColors.red)),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(period,
                              style: AppTypography.caption.copyWith(
                                  fontSize: 11, color: AppColors.textDim)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(plan.priceTextIn(AppLocalizations.of(context).localeName.startsWith('ar')),
                        style: AppTypography.title.copyWith(
                            fontSize: 15.5,
                            color:
                                held ? AppColors.red : AppColors.textPrimary)),
                  ],
                ),
                if (held && renews != null) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(Icons.verified_outlined,
                          size: 13, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                          '${l.membershipRenewsOn} ${renews.day}/${renews.month}/${renews.year}',
                          style: AppTypography.caption.copyWith(
                              fontSize: 11.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ],
                if (plan.featuresFor(arabic).isNotEmpty) ...[
                  const SizedBox(height: 9),
                  MembershipFeatureGrid(features: plan.featuresFor(arabic)),
                ],
                if (actionLabel != null) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: GestureDetector(
                      onTap: onAction,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 13, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                              color: held
                                  ? const Color(0x66E6171F)
                                  : AppColors.hairlineStrong),
                        ),
                        child: Text(actionLabel!,
                            style: AppTypography.label.copyWith(
                                fontSize: 12,
                                color: held
                                    ? AppColors.red
                                    : AppColors.textPrimary)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (held)
            Positioned(
              top: -9,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(7)),
                child: Text(l.membershipSelected,
                    style: AppTypography.label
                        .copyWith(fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }
}

/// The tier's inclusions in two columns, each with its tick. A single inclusion
/// takes the whole width instead of a half-empty row.
class MembershipFeatureGrid extends StatelessWidget {
  const MembershipFeatureGrid({required this.features});

  final List<String> features;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < features.length; i += 2) {
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: MembershipFeature(text: features[i])),
            const SizedBox(width: 10),
            Expanded(
              child: i + 1 < features.length
                  ? MembershipFeature(text: features[i + 1])
                  : const SizedBox(),
            ),
          ],
        ),
      ));
    }
    return Column(children: rows);
  }
}

class MembershipFeature extends StatelessWidget {
  const MembershipFeature({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_rounded, size: 14, color: AppColors.greenBright),
        const SizedBox(width: 5),
        Expanded(
          child: Text(text,
              style: AppTypography.caption
                  .copyWith(fontSize: 11.5, color: AppColors.textSecondary)),
        ),
      ],
    );
  }
}
