import 'package:flutter/material.dart';

import '../lib/core/ui/theme/app_colors.dart';
import '../lib/core/ui/theme/app_typography.dart';
import '../lib/core/ui/widgets/script_text.dart';

/// A tier as the coach sells it: name, price, what it gives, and the period.
class PreviewTier {
  const PreviewTier({
    required this.icon,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    required this.periodAr,
    required this.periodEn,
    required this.featuresAr,
    required this.featuresEn,
    this.badgeAr,
    this.badgeEn,
  });

  final IconData icon;
  final String nameAr;
  final String nameEn;
  final String price;
  final String periodAr;
  final String periodEn;
  final List<String> featuresAr;
  final List<String> featuresEn;
  final String? badgeAr;
  final String? badgeEn;
}

const previewTiers = <PreviewTier>[
  PreviewTier(
    icon: Icons.calendar_month_outlined,
    nameAr: 'شهري',
    nameEn: 'Monthly',
    price: 'EGP 450',
    periodAr: 'كل شهر',
    periodEn: 'per month',
    featuresAr: ['٤ حصص', 'متابعة أسبوعية'],
    featuresEn: ['4 sessions', 'Weekly follow-up'],
  ),
  PreviewTier(
    icon: Icons.workspace_premium_outlined,
    nameAr: '٣ شهور',
    nameEn: '3 Months',
    price: 'EGP 1,200',
    periodAr: 'كل ٣ شهور',
    periodEn: 'every 3 months',
    featuresAr: ['٣٠ حصة', 'متابعة أسبوعية', 'خطة أكل', 'متابعة الوزن'],
    featuresEn: [
      '30 sessions',
      'Weekly follow-up',
      'Nutrition plan',
      'Weight tracking'
    ],
    badgeAr: 'الأوفر',
    badgeEn: 'Best value',
  ),
  PreviewTier(
    icon: Icons.diamond_outlined,
    nameAr: '٦ شهور',
    nameEn: '6 Months',
    price: 'EGP 2,200',
    periodAr: 'كل ٦ شهور',
    periodEn: 'every 6 months',
    featuresAr: ['٦٠ حصة', 'متابعة أسبوعية', 'خطة أكل', 'متابعة الوزن'],
    featuresEn: [
      '60 sessions',
      'Weekly follow-up',
      'Nutrition plan',
      'Weight tracking'
    ],
  ),
];

/// The memberships screen: the tiers as rows, each with its price, its features
/// in two columns and a way into its details, and the tier he holds marked
/// selected.
///
/// Nothing here is wired to the app. It exists so the shape can be looked at and
/// approved before the real screen is touched.
class MembershipListPreview extends StatelessWidget {
  const MembershipListPreview({super.key, this.heldIndex = 1});

  /// The tier he already holds, or null when he holds none.
  final int? heldIndex;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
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
            for (var i = 0; i < previewTiers.length; i++) ...[
              _tierRow(arabic, previewTiers[i], i == heldIndex),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 4),
            Text(
                arabic
                    ? 'اختار باقة تشوف تفاصيلها، وبعدها ارفع إيصال التحويل.'
                    : 'Pick a tier to see its details, then upload the transfer receipt.',
                style: AppTypography.caption
                    .copyWith(fontSize: 11, color: AppColors.textDim)),
          ],
        ),
      ),
    );
  }

  Widget _tierRow(bool arabic, PreviewTier tier, bool held) {
    final features = arabic ? tier.featuresAr : tier.featuresEn;
    final badge = arabic ? tier.badgeAr : tier.badgeEn;
    final name = arabic ? tier.nameAr : tier.nameEn;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: held ? AppColors.red : AppColors.hairline),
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
                      child: Icon(tier.icon,
                          size: 16,
                          color:
                              held ? AppColors.red : AppColors.textSecondary),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ScriptText(name,
                                  style: AppTypography.title
                                      .copyWith(fontSize: 16)),
                              if (badge != null) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: const Color(0x29FF3B3B),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(badge,
                                      style: AppTypography.label.copyWith(
                                          fontSize: 9.5, color: AppColors.red)),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 1),
                          ScriptText(arabic ? tier.periodAr : tier.periodEn,
                              style: AppTypography.caption.copyWith(
                                  fontSize: 11, color: AppColors.textDim)),
                        ],
                      ),
                    ),
                    Text(tier.price,
                        style: AppTypography.title.copyWith(
                            fontSize: 15.5,
                            color:
                                held ? AppColors.red : AppColors.textPrimary)),
                  ],
                ),
                const SizedBox(height: 9),
                _featureGrid(arabic, features),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: AppColors.hairlineStrong),
                    ),
                    child: Text(arabic ? 'تفاصيل' : 'Details',
                        style: AppTypography.label.copyWith(fontSize: 12)),
                  ),
                ),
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
                child: Text(arabic ? 'مختارة' : 'SELECTED',
                    style: AppTypography.label
                        .copyWith(fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }

  /// The features in two columns, each with its tick.
  Widget _featureGrid(bool arabic, List<String> features) {
    final rows = <Widget>[];
    for (var i = 0; i < features.length; i += 2) {
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Expanded(child: _feature(features[i])),
            const SizedBox(width: 10),
            Expanded(
                child: i + 1 < features.length
                    ? _feature(features[i + 1])
                    : const SizedBox()),
          ],
        ),
      ));
    }
    return Column(children: rows);
  }

  Widget _feature(String text) {
    return Row(
      children: [
        const Icon(Icons.check, size: 13, color: AppColors.greenBright),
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

/// One tier's details: what it gives, the transfer receipt, and one button. When
/// he already holds it the receipt goes away and the button cancels instead.
class MembershipDetailPreview extends StatelessWidget {
  const MembershipDetailPreview(
      {super.key, this.tierIndex = 1, this.subscribed = false});

  final int tierIndex;
  final bool subscribed;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final tier = previewTiers[tierIndex];
    final features = arabic ? tier.featuresAr : tier.featuresEn;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
          children: [
            Row(
              children: [
                Icon(arabic ? Icons.arrow_forward : Icons.arrow_back,
                    size: 20, color: AppColors.textSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: ScriptText(arabic ? 'تفاصيل الباقة' : 'Tier details',
                      style: AppTypography.title.copyWith(fontSize: 17)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: subscribed ? AppColors.red : AppColors.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(tier.icon,
                          size: 18,
                          color: subscribed
                              ? AppColors.red
                              : AppColors.textSecondary),
                      const SizedBox(width: 8),
                      ScriptText(arabic ? tier.nameAr : tier.nameEn,
                          style: AppTypography.title.copyWith(fontSize: 18)),
                      const Spacer(),
                      Text(tier.price,
                          style: AppTypography.title.copyWith(
                              fontSize: 18,
                              color: subscribed
                                  ? AppColors.red
                                  : AppColors.textPrimary)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  ScriptText(arabic ? tier.periodAr : tier.periodEn,
                      style: AppTypography.caption
                          .copyWith(fontSize: 11.5, color: AppColors.textDim)),
                  if (subscribed) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.verified_outlined,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 6),
                        ScriptText(
                            arabic
                                ? 'بيتجدد في ١٥ مارس ٢٠٢٧'
                                : 'Renews on 15 March 2027',
                            style: AppTypography.caption.copyWith(
                                fontSize: 11.5,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  for (final feature in features)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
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
                    : (arabic ? 'ابعت الطلب' : 'Send the request'),
                style: AppTypography.title.copyWith(
                    fontSize: 16,
                    color: subscribed ? AppColors.red : Colors.white)),
          ),
        ),
      ),
    );
  }
}
