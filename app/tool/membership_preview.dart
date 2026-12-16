import 'package:flutter/material.dart';

import '../lib/core/ui/theme/app_colors.dart';
import '../lib/core/ui/theme/app_typography.dart';
import '../lib/core/ui/widgets/screen_header.dart';
import '../lib/core/ui/widgets/script_text.dart';

/// A tier as the coach sells it.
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

/// The memberships screen he already has, in the app's own language: the coach
/// at the top with the fields we really store, his tiers as rows with their
/// price and features, the tier he holds carrying the way out of it, and the
/// receipt and the send button when he holds nothing.
///
/// One screen, no new route. Nothing here is wired to the app: it exists so the
/// shape can be looked at and approved before the real screen is touched.
class MembershipPreview extends StatelessWidget {
  const MembershipPreview(
      {super.key, this.subscribed = false, this.coachAvatar});

  /// Whether he holds the three-month tier.
  final bool subscribed;

  /// The coach's photo, when he has one.
  final ImageProvider? coachAvatar;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final heldIndex = subscribed ? 1 : -1;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _header(arabic),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                children: [
                  _coach(arabic),
                  const SizedBox(height: 18),
                  ScriptText(arabic ? 'اختار باقتك' : 'Choose your tier',
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 10),
                  for (var i = 0; i < previewTiers.length; i++) ...[
                    _tierRow(arabic, previewTiers[i], i == heldIndex),
                    const SizedBox(height: 10),
                  ],
                  if (!subscribed) ...[
                    const SizedBox(height: 8),
                    ScriptText(arabic ? 'إيصال التحويل' : 'Transfer receipt',
                        style: AppTypography.title.copyWith(fontSize: 15)),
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
                                    style: AppTypography.label
                                        .copyWith(fontSize: 14)),
                                const SizedBox(height: 3),
                                Text(
                                    arabic
                                        ? 'صورة أو PDF للتحويل'
                                        : 'A photo or a PDF of the transfer',
                                    style: AppTypography.caption
                                        .copyWith(fontSize: 11)),
                              ],
                            ),
                          ),
                          Text(arabic ? 'اختار ملف' : 'Choose file',
                              style: AppTypography.label.copyWith(
                                  fontSize: 12, color: AppColors.red)),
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
          ],
        ),
      ),
      bottomNavigationBar: subscribed
          ? null
          : SafeArea(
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
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ScriptText(arabic ? 'ابعت الطلب' : 'Send the request',
                      style: AppTypography.title
                          .copyWith(fontSize: 16, color: Colors.white)),
                ),
              ),
            ),
    );
  }

  Widget _header(bool arabic) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 32, 10, 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 44,
            child: Icon(Icons.arrow_forward,
                size: 20, color: AppColors.textSecondary),
          ),
          Expanded(
            child: Text(arabic ? 'العضويات' : 'Memberships',
                textAlign: TextAlign.center,
                style: AppTypography.title.copyWith(fontSize: 17)),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  /// The coach as we store him: his photo, his name, and the two things we hold
  /// beside them. Nothing here is a number we do not have.
  Widget _coach(bool arabic) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceAlt,
            border: Border.all(color: AppColors.hairlineStrong),
            image: coachAvatar == null
                ? null
                : DecorationImage(image: coachAvatar!, fit: BoxFit.cover),
          ),
          child: coachAvatar != null
              ? null
              : const Icon(Icons.person_outline,
                  size: 24, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(arabic ? 'أحمد شوقي' : 'Ahmed Shawky',
                  style: AppTypography.title.copyWith(fontSize: 17)),
              const SizedBox(height: 3),
              Row(
                children: [
                  ScriptText(arabic ? 'قوة وتضخيم' : 'Strength & Muscle',
                      style: AppTypography.caption
                          .copyWith(fontSize: 11.5, color: AppColors.textDim)),
                  const SizedBox(width: 8),
                  const Icon(Icons.star_rounded,
                      size: 13, color: AppColors.gold),
                  const SizedBox(width: 3),
                  Text('4.6',
                      style: AppTypography.caption.copyWith(
                          fontSize: 11.5, color: AppColors.textSecondary)),
                  const SizedBox(width: 3),
                  Text(arabic ? '(١٧ مراجعة)' : '(17 reviews)',
                      style: AppTypography.caption
                          .copyWith(fontSize: 11, color: AppColors.textDim)),
                ],
              ),
            ],
          ),
        ),
      ],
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
                if (held) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(Icons.verified_outlined,
                          size: 13, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      ScriptText(
                          arabic
                              ? 'بيتجدد في ١٥ مارس ٢٠٢٧'
                              : 'Renews on 15 March 2027',
                          style: AppTypography.caption.copyWith(
                              fontSize: 11.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ],
                const SizedBox(height: 9),
                _featureGrid(features),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                          color: held
                              ? const Color(0x66E6171F)
                              : AppColors.hairlineStrong),
                    ),
                    child: Text(
                        held
                            ? (arabic ? 'إلغاء الاشتراك' : 'Cancel membership')
                            : (arabic ? 'اختار الباقة' : 'Choose this tier'),
                        style: AppTypography.label.copyWith(
                            fontSize: 12,
                            color:
                                held ? AppColors.red : AppColors.textPrimary)),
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
  Widget _featureGrid(List<String> features) {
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
