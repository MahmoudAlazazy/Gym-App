import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../memberships/domain/entities/membership_plan.dart';

/// Checkout, as an interface only.
///
/// He parked payment on purpose, so this screen shows exactly what would be
/// bought and exactly what is missing: no card field pretends to work, and the
/// button says payments are not connected. Nothing here charges anything.
class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({
    super.key,
    required this.plan,
    this.coachName,
    this.onPayByReceipt,
  });

  final MembershipPlan plan;
  final String? coachName;

  /// Opens the transfer-receipt step, which is how a client pays today. Null
  /// when there is no way to send a receipt, and then the button is off.
  final VoidCallback? onPayByReceipt;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 34, 12, 0),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Text(AppLocalizations.of(context).checkoutTitle,
                      style: AppTypography.screenTitle
                          .copyWith(fontSize: 26, height: 0.95)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
                children: [
                  _card(
                    title: AppLocalizations.of(context).whatYouAreBuying,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(
                            plan.nameFor(
                                Localizations.localeOf(context).languageCode ==
                                    'ar'),
                            style: AppTypography.title
                                .copyWith(fontSize: 18, letterSpacing: -0.2)),
                        if (coachName != null) ...[
                          const SizedBox(height: 3),
                          Text(
                              AppLocalizations.of(context)
                                  .withCoach(coachName!),
                              style: AppTypography.subtitle
                                  .copyWith(fontSize: 12.5)),
                        ],
                        const SizedBox(height: 10),
                        _row(
                            AppLocalizations.of(context).checkoutPrice,
                            Formatters.egp(plan.priceMinor,
                                    arabic: AppLocalizations.of(context)
                                        .localeName
                                        .startsWith('ar')) +
                                (plan.isMonthly
                                    ? ' ${AppLocalizations.of(context).checkoutPerMonth}'
                                    : ' ${AppLocalizations.of(context).checkoutPerMonths(plan.intervalMonths)}')),
                        _row(
                            AppLocalizations.of(context).checkoutBilled,
                            plan.isMonthly
                                ? AppLocalizations.of(context).checkoutMonthly
                                : AppLocalizations.of(context)
                                    .checkoutEveryMonths(plan.intervalMonths)),
                        if (plan.sessionsPerMonth != null &&
                            plan.sessionsPerMonth! > 0)
                          _row(
                              AppLocalizations.of(context).checkoutSessions,
                              AppLocalizations.of(context)
                                  .checkoutSessionsAMonth(
                                      plan.sessionsPerMonth!)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _card(
                    title: AppLocalizations.of(context).paymentMethod,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.credit_card_outlined,
                                size: 18, color: AppColors.textMuted),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                  AppLocalizations.of(context).cardNotConnected,
                                  style: AppTypography.label
                                      .copyWith(fontSize: 13.5)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppLocalizations.of(context).checkoutParked,
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 12.5, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (onPayByReceipt != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                child: SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onPayByReceipt,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                        AppLocalizations.of(context).checkoutPayByReceipt,
                        style: AppTypography.label.copyWith(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTypography.label.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 1.2,
                  color: AppColors.textDim)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: AppTypography.subtitle.copyWith(fontSize: 12)),
            ),
            Expanded(
              child: Text(value,
                  style: AppTypography.label
                      .copyWith(fontSize: 13.5, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
