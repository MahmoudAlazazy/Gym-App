import 'package:fit_club_coach/core/ui/theme/app_colors.dart';
import 'package:fit_club_coach/core/ui/theme/app_typography.dart';
import 'package:fit_club_coach/core/ui/widgets/script_text.dart';
import 'package:flutter/material.dart';

enum PreviewStatus { approved, pending, rejected, retired }

class PreviewTier {
  const PreviewTier({
    required this.nameAr,
    required this.nameEn,
    required this.price,
    required this.periodAr,
    required this.periodEn,
    required this.featuresAr,
    required this.featuresEn,
    required this.status,
    this.reasonAr,
    this.reasonEn,
  });

  final String nameAr;
  final String nameEn;
  final String price;
  final String periodAr;
  final String periodEn;
  final List<String> featuresAr;
  final List<String> featuresEn;
  final PreviewStatus status;
  final String? reasonAr;
  final String? reasonEn;
}

const _tiers = <PreviewTier>[
  PreviewTier(
    nameAr: '٣ شهور',
    nameEn: '3 Months',
    price: 'EGP 1,200',
    periodAr: 'كل ٣ شهور',
    periodEn: 'every 3 months',
    featuresAr: ['١٢ حصة', 'متابعة أسبوعية', 'خطة أكل'],
    featuresEn: ['12 sessions', 'Weekly follow-up', 'Nutrition plan'],
    status: PreviewStatus.approved,
  ),
  PreviewTier(
    nameAr: 'شهري',
    nameEn: 'Monthly',
    price: 'EGP 450',
    periodAr: 'كل شهر',
    periodEn: 'per month',
    featuresAr: ['٤ حصص', 'متابعة أسبوعية'],
    featuresEn: ['4 sessions', 'Weekly follow-up'],
    status: PreviewStatus.pending,
  ),
  PreviewTier(
    nameAr: '٦ شهور',
    nameEn: '6 Months',
    price: 'EGP 2,200',
    periodAr: 'كل ٦ شهور',
    periodEn: 'every 6 months',
    featuresAr: ['٦٠ حصة', 'متابعة أسبوعية', 'خطة أكل'],
    featuresEn: ['60 sessions', 'Weekly follow-up', 'Nutrition plan'],
    status: PreviewStatus.rejected,
    reasonAr: 'السعر مش واضح، اكتب السعر النهائي بالجنيه.',
    reasonEn: 'The price is unclear. Write the final price in EGP.',
  ),
  PreviewTier(
    nameAr: '١٢ شهر',
    nameEn: '12 Months',
    price: 'EGP 4,000',
    periodAr: 'كل ١٢ شهر',
    periodEn: 'every 12 months',
    featuresAr: ['١٢٠ حصة'],
    featuresEn: ['120 sessions'],
    status: PreviewStatus.retired,
  ),
];

/// The coach's tiers drawn as the client's memberships are drawn: the tier and
/// its price on one side, what it includes on the other, with the review state
/// added. A preview only: nothing here is wired to the app.
class PlansCardPreview extends StatelessWidget {
  const PlansCardPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.red,
        foregroundColor: Colors.white,
        onPressed: () {},
        child: const Icon(Icons.add, size: 26),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(arabic ? 'حسابي' : 'Profile',
                      style: AppTypography.caption.copyWith(
                          fontSize: 11,
                          color: AppColors.textDim,
                          letterSpacing: 0.4)),
                  const SizedBox(height: 2),
                  Text(arabic ? 'خططي' : 'My plans',
                      style: AppTypography.screenTitle.copyWith(fontSize: 28)),
                  const SizedBox(height: 6),
                  Text(
                      arabic
                          ? 'أي إضافة أو تعديل بيتبعت للمراجعة، والعميل بيشوف الخطة بعد الموافقة.'
                          : 'A new or changed tier goes to review, and a client sees it once it is approved.',
                      style: AppTypography.caption.copyWith(
                          fontSize: 11.5,
                          color: AppColors.textDim,
                          height: 1.4)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                itemCount: _tiers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) => _card(arabic, _tiers[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String feature) {
    final f = feature.toLowerCase();
    if (f.contains('session') || f.contains('حصة')) {
      return Icons.fitness_center_rounded;
    }
    if (f.contains('follow') || f.contains('متابعة')) {
      return Icons.event_repeat_rounded;
    }
    if (f.contains('nutrition') || f.contains('أكل')) {
      return Icons.restaurant_rounded;
    }
    return Icons.check_circle_outline_rounded;
  }

  Widget _card(bool arabic, PreviewTier tier) {
    final retired = tier.status == PreviewStatus.retired;
    final rejected = tier.status == PreviewStatus.rejected;
    final features = arabic ? tier.featuresAr : tier.featuresEn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              decoration: BoxDecoration(
                color: retired ? AppColors.surface : const Color(0xFF150E0F),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: rejected
                      ? const Color(0x55E6171F)
                      : tier.status == PreviewStatus.pending
                          ? const Color(0x55FFC53D)
                          : AppColors.hairlineStrong,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.calendar_month_rounded,
                      size: 18,
                      color: retired ? AppColors.textDim : AppColors.red),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 134,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(arabic ? tier.nameAr : tier.nameEn,
                            maxLines: 2,
                            style: AppTypography.title.copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: retired
                                    ? AppColors.textDim
                                    : Colors.white)),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(tier.price,
                                  style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: retired
                                          ? AppColors.textDim
                                          : AppColors.red)),
                              const SizedBox(width: 4),
                              ScriptText(arabic ? tier.periodAr : tier.periodEn,
                                  style: AppTypography.subtitle.copyWith(
                                      fontSize: 10.5,
                                      color: AppColors.textDim)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(children: [
                          Flexible(
                            child: ScriptText(arabic ? 'تعديل' : 'Edit',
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
                        for (final feature in features)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(_iconFor(feature),
                                    size: 12, color: AppColors.textDim),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(feature,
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
            // The state rides the card's corner, the way "selected" rides the
            // client's card, so it is read before anything inside the card.
            Positioned(
              top: -9,
              right: 12,
              child: _badge(arabic, tier.status),
            ),
          ],
        ),
        if (rejected && (tier.reasonAr != null || tier.reasonEn != null))
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: const Color(0x14E6171F),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 14, color: AppColors.red),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ScriptText(
                        arabic
                            ? 'النادي رفض الخطة دي: ${tier.reasonAr}'
                            : 'The club refused this tier: ${tier.reasonEn}',
                        style: AppTypography.caption.copyWith(
                            fontSize: 11.5, height: 1.4, color: AppColors.red)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _badge(bool arabic, PreviewStatus status) {
    final (label, color) = switch (status) {
      PreviewStatus.approved => (
          arabic ? 'معتمدة' : 'Approved',
          const Color(0xFF1F8A4C)
        ),
      PreviewStatus.pending => (
          arabic ? 'قيد المراجعة' : 'In review',
          const Color(0xFFB8860B)
        ),
      PreviewStatus.rejected => (arabic ? 'مرفوضة' : 'Refused', AppColors.red),
      PreviewStatus.retired => (
          arabic ? 'متوقفة' : 'Retired',
          const Color(0xFF4A4A4A)
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: const TextStyle(
              fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }
}
