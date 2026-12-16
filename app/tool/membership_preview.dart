import 'package:flutter/material.dart';

import '../lib/core/ui/theme/app_colors.dart';
import '../lib/core/ui/theme/app_typography.dart';
import '../lib/core/ui/widgets/script_text.dart';

/// A preview of the membership page in the app's own language, not the shipped
/// screen. One screen with two states: choosing a tier and sending the receipt
/// when he holds nothing, and his own tier marked selected with the fixed button
/// cancelling the membership when he does.
///
/// Nothing here is wired to the app. It exists so the shape can be looked at and
/// approved before the real screen is touched.
class MembershipPreview extends StatelessWidget {
  const MembershipPreview({super.key, this.subscribed = false});

  /// Whether he already holds the three-month tier.
  final bool subscribed;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
          children: [
            Row(
              children: [
                Expanded(
                  child: ScriptText(arabic ? 'العضويات' : 'Memberships',
                      style: AppTypography.screenTitleFor(
                          Directionality.of(context))),
                ),
                const Icon(Icons.receipt_long_outlined,
                    size: 22, color: AppColors.textSecondary),
              ],
            ),
            const SizedBox(height: 2),
            ScriptText(arabic ? 'مع أحمد شوقي' : 'with Ahmed Shawky',
                style: AppTypography.subtitle
                    .copyWith(fontSize: 13, color: AppColors.textDim)),
            const SizedBox(height: 16),
            if (subscribed) ...[
              _heldRow(arabic),
              const SizedBox(height: 20),
            ],
            ScriptText(arabic ? 'اختار باقتك' : 'Choose your tier',
                style: AppTypography.title.copyWith(fontSize: 16)),
            const SizedBox(height: 10),
            _tier(
              arabic: arabic,
              icon: Icons.calendar_month_outlined,
              title: arabic ? 'شهري' : 'Monthly',
              price: 'EGP 450',
              under: arabic ? 'كل شهر' : 'per month',
              features: arabic
                  ? ['٤ حصص', 'متابعة أسبوعية']
                  : ['4 sessions', 'Weekly follow-up'],
            ),
            const SizedBox(height: 10),
            _tier(
              arabic: arabic,
              icon: Icons.workspace_premium_outlined,
              title: arabic ? '٣ شهور' : '3 Months',
              price: 'EGP 1,200',
              under: arabic ? 'كل ٣ شهور' : 'every 3 months',
              features: arabic
                  ? ['٣٠ حصة', 'متابعة أسبوعية', 'خطة أكل']
                  : ['30 sessions', 'Weekly follow-up', 'Nutrition plan'],
              badge: arabic ? 'الأوفر' : 'Best value',
              selected: subscribed,
            ),
            const SizedBox(height: 10),
            _tier(
              arabic: arabic,
              icon: Icons.diamond_outlined,
              title: arabic ? '٦ شهور' : '6 Months',
              price: 'EGP 2,200',
              under: arabic ? 'كل ٦ شهور' : 'every 6 months',
              features: arabic
                  ? ['٦٠ حصة', 'متابعة أسبوعية', 'خطة أكل']
                  : ['60 sessions', 'Weekly follow-up', 'Nutrition plan'],
            ),
            if (!subscribed) ...[
              const SizedBox(height: 20),
              ScriptText(arabic ? 'إيصال التحويل' : 'Transfer receipt',
                  style: AppTypography.title.copyWith(fontSize: 16)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.upload_file_rounded,
                        size: 20, color: AppColors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScriptText(
                              arabic
                                  ? 'ارفع صورة الإيصال'
                                  : 'Upload the receipt photo',
                              style:
                                  AppTypography.label.copyWith(fontSize: 14)),
                          const SizedBox(height: 3),
                          Text(
                              arabic
                                  ? 'صورة أو PDF للتحويل'
                                  : 'A photo or a PDF of the transfer',
                              style:
                                  AppTypography.caption.copyWith(fontSize: 11)),
                        ],
                      ),
                    ),
                    Text(arabic ? 'اختار' : 'Choose',
                        style: AppTypography.label
                            .copyWith(fontSize: 12, color: AppColors.red)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                  arabic
                      ? 'حوّل على رقم الحساب وبعت صورة الإيصال، والمدرب يراجعه ويوافق.'
                      : 'Transfer to the account, send the receipt, and the coach reviews it.',
                  style: AppTypography.caption
                      .copyWith(fontSize: 11, color: AppColors.textDim)),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.navBackground,
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: subscribed ? Colors.transparent : AppColors.red,
              borderRadius: BorderRadius.circular(14),
              border: subscribed ? Border.all(color: AppColors.red) : null,
            ),
            child: ScriptText(
                subscribed
                    ? (arabic ? 'إلغاء الاشتراك' : 'Cancel membership')
                    : (arabic
                        ? 'كمل بالاشتراك'
                        : 'Continue with the membership'),
                style: AppTypography.title.copyWith(
                    fontSize: 16,
                    color: subscribed ? AppColors.red : Colors.white)),
          ),
        ),
      ),
    );
  }

  /// The membership he holds: a quiet bordered row with the name and the renewal
  /// date. Cancelling lives in the fixed button, not here.
  Widget _heldRow(bool arabic) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_outlined,
                  size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 7),
              Text(arabic ? 'اشتراكك الحالي' : 'Your membership',
                  style: AppTypography.caption
                      .copyWith(fontSize: 12, color: AppColors.textSecondary)),
              const Spacer(),
              ScriptText(arabic ? '٣ شهور' : '3 Months',
                  style: AppTypography.label.copyWith(fontSize: 14)),
            ],
          ),
          const SizedBox(height: 6),
          ScriptText(
              arabic ? 'بيتجدد في ١٥ مارس ٢٠٢٧' : 'Renews on 15 March 2027',
              style: AppTypography.caption
                  .copyWith(fontSize: 11.5, color: AppColors.textDim)),
        ],
      ),
    );
  }

  Widget _tier({
    required bool arabic,
    required IconData icon,
    required String title,
    required String price,
    required String under,
    required List<String> features,
    bool selected = false,
    String? badge,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: selected ? AppColors.red : AppColors.hairline),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon,
                        size: 17,
                        color:
                            selected ? AppColors.red : AppColors.textSecondary),
                    const SizedBox(width: 7),
                    ScriptText(title,
                        style: AppTypography.title.copyWith(fontSize: 16)),
                    if (badge != null) ...[
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0x29FF3B3B),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(badge,
                            style: AppTypography.label
                                .copyWith(fontSize: 10, color: AppColors.red)),
                      ),
                    ],
                    const Spacer(),
                    Text(price,
                        style: AppTypography.title.copyWith(
                            fontSize: 16,
                            color: selected
                                ? AppColors.red
                                : AppColors.textPrimary)),
                  ],
                ),
                const SizedBox(height: 2),
                ScriptText(under,
                    style: AppTypography.caption
                        .copyWith(fontSize: 11, color: AppColors.textDim)),
                const SizedBox(height: 9),
                for (final feature in features)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        const Icon(Icons.check,
                            size: 14, color: AppColors.greenBright),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(feature,
                              style: AppTypography.caption.copyWith(
                                  fontSize: 12,
                                  color: AppColors.textSecondary)),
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
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(7)),
                child: Text(arabic ? 'مختارة' : 'SELECTED',
                    style: AppTypography.label
                        .copyWith(fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }
}
