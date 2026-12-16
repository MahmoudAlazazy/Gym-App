import 'package:flutter/material.dart';

import '../lib/core/ui/theme/app_colors.dart';
import '../lib/core/ui/theme/app_typography.dart';
import '../lib/core/ui/widgets/script_text.dart';

/// A preview of the membership page in the app's own language, not the shipped
/// screen: big italic title, the current membership in the same red card the
/// plan screen gives the next session, tiers as bordered theme cards with the
/// features as chips, and every word in Arabic.
///
/// Nothing here is wired to the app. It exists so the shape can be looked at and
/// approved before the real screen is touched.
class MembershipPreview extends StatelessWidget {
  const MembershipPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: ScriptText(arabic ? 'العضويات' : 'Memberships',
                      style: AppTypography.screenTitleFor(Directionality.of(context))),
                ),
                const Icon(Icons.receipt_long_outlined, size: 22, color: AppColors.textSecondary),
              ],
            ),
            const SizedBox(height: 2),
            ScriptText(arabic ? 'مع أحمد شوقي' : 'with Ahmed Shawky',
                style: AppTypography.subtitle.copyWith(fontSize: 13, color: AppColors.textDim)),
            const SizedBox(height: 18),
            _heldCard(arabic),
            const SizedBox(height: 22),
            ScriptText(arabic ? 'اختار باقتك' : 'Choose your tier',
                style: AppTypography.title.copyWith(fontSize: 16)),
            const SizedBox(height: 10),
            _tier(
              arabic: arabic,
              title: arabic ? 'شهري' : 'Monthly',
              price: 'EGP 450',
              period: arabic ? 'كل شهر' : 'per month',
              features: arabic
                  ? ['٤ حصص', 'متابعة أسبوعية']
                  : ['4 sessions', 'Weekly follow-up'],
              selected: false,
            ),
            const SizedBox(height: 10),
            _tier(
              arabic: arabic,
              title: arabic ? '٣ شهور' : '3 Months',
              price: 'EGP 1,200',
              period: arabic ? 'كل ٣ شهور' : 'every 3 months',
              features: arabic
                  ? ['٣٠ حصة', 'متابعة أسبوعية', 'خطة أكل']
                  : ['30 sessions', 'Weekly follow-up', 'Nutrition plan'],
              selected: true,
              badge: arabic ? 'الأوفر' : 'Best value',
            ),
            const SizedBox(height: 22),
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
                  const Icon(Icons.upload_file_rounded, size: 20, color: AppColors.red),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(arabic ? 'ارفع صورة الإيصال' : 'Upload the receipt photo',
                            style: AppTypography.label.copyWith(fontSize: 14)),
                        const SizedBox(height: 3),
                        Text(arabic ? 'صورة أو PDF للتحويل' : 'A photo or a PDF of the transfer',
                            style: AppTypography.caption.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                  Text(arabic ? 'اختار' : 'Choose',
                      style: AppTypography.label.copyWith(fontSize: 12, color: AppColors.red)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.red,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ScriptText(arabic ? 'ابعت الطلب' : 'Send the request',
                  style: AppTypography.title.copyWith(fontSize: 16, color: Colors.white)),
            ),
            const SizedBox(height: 10),
            Text(arabic
                    ? 'حوّل على رقم الحساب وبعت صورة الإيصال، والمدرب يراجعه ويوافق.'
                    : 'Transfer to the account, send the receipt, and the coach reviews it.',
                style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textDim)),
          ],
        ),
      ),
    );
  }

  /// The membership he holds, in the card the plan screen gives the next session.
  Widget _heldCard(bool arabic) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x33E6171F)),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF7A1216), Color(0xFF3A0C0E), AppColors.surfaceDeep],
          stops: [0, 0.55, 1],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                ScriptText(arabic ? 'اشتراكك الحالي' : 'Your membership',
                    style: AppTypography.caption.copyWith(fontSize: 12, color: const Color(0xFFE8D6D6))),
                const SizedBox(height: 4),
                ScriptText(arabic ? '٣ شهور' : '3 Months',
                    style: AppTypography.title.copyWith(fontSize: 22, letterSpacing: -0.3)),
                const SizedBox(height: 6),
                ScriptText(arabic ? 'بيتجدد في ١٥ مارس ٢٠٢٧' : 'Renews on 15 March 2027',
                    style: AppTypography.subtitle.copyWith(fontSize: 13, color: const Color(0xFFE8D6D6))),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: const Color(0x66FFFFFF)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person_off_outlined, size: 16, color: Colors.white),
                      const SizedBox(width: 7),
                      Text(arabic ? 'إلغاء الاشتراك' : 'Cancel membership',
                          style: AppTypography.label.copyWith(fontSize: 12.5, color: Colors.white)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 14,
            top: -11,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(8)),
              child: Text(arabic ? 'الحالي' : 'CURRENT',
                  style: AppTypography.label.copyWith(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tier({
    required bool arabic,
    required String title,
    required String price,
    required String period,
    required List<String> features,
    bool selected = false,
    String? badge,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected ? AppColors.red : AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ScriptText(title, style: AppTypography.title.copyWith(fontSize: 17)),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0x29FF3B3B),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(badge,
                      style: AppTypography.label.copyWith(fontSize: 10.5, color: AppColors.red)),
                ),
              const SizedBox(width: 8),
              Text(price, style: AppTypography.title.copyWith(fontSize: 17, color: AppColors.red)),
            ],
          ),
          const SizedBox(height: 2),
          ScriptText(period,
              style: AppTypography.caption.copyWith(fontSize: 11.5, color: AppColors.textDim)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final feature in features)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Text(feature,
                      style: AppTypography.caption.copyWith(fontSize: 11.5)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
