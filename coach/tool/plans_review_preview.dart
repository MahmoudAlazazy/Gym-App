import 'package:flutter/material.dart';

import '../lib/core/ui/theme/app_colors.dart';
import '../lib/core/ui/theme/app_typography.dart';
import '../lib/core/ui/widgets/script_text.dart';

/// What a tier's state looks like on the coach's plans page.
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

/// A count in the digits the reader uses.
String _arabicDigits(String value) {
  const western = '0123456789';
  const eastern = '٠١٢٣٤٥٦٧٨٩';
  return value.split('').map((c) {
    final i = western.indexOf(c);
    return i < 0 ? c : eastern[i];
  }).join();
}

/// The coach's plans page with each tier's review state on it. A preview only:
/// nothing here is wired to the app.
class PlansReviewPreview extends StatelessWidget {
  const PlansReviewPreview({super.key});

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
                  Text(arabic ? 'البروفايل' : 'Profile',
                      style: AppTypography.caption.copyWith(
                          fontSize: 11, color: AppColors.textDim, letterSpacing: 0.4)),
                  const SizedBox(height: 2),
                  Text(arabic ? 'خططي' : 'My plans',
                      style: AppTypography.screenTitle.copyWith(fontSize: 28)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                  arabic
                      ? 'أي إضافة أو تعديل بيتبعت للمراجعة، والعميل بيشوف الخطة بعد ما تتوافق.'
                      : 'A new or changed tier goes to review, and a client sees it once it is approved.',
                  style: AppTypography.caption
                      .copyWith(fontSize: 11.5, color: AppColors.textDim, height: 1.4)),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                itemCount: _tiers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _card(arabic, _tiers[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(bool arabic, PreviewTier tier) {
    final retired = tier.status == PreviewStatus.retired;
    final rejected = tier.status == PreviewStatus.rejected;
    final features = arabic ? tier.featuresAr : tier.featuresEn;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: rejected
              ? const Color(0x55E6171F)
              : tier.status == PreviewStatus.pending
                  ? const Color(0x55FFC53D)
                  : AppColors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: ScriptText(arabic ? tier.nameAr : tier.nameEn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(
                        fontSize: 15,
                        color: retired ? AppColors.textDim : Colors.white)),
              ),
              const SizedBox(width: 8),
              _chip(arabic, tier.status),
              const Spacer(),
              Text(tier.price,
                  style: AppTypography.label.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: retired ? AppColors.textDim : AppColors.red)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              ScriptText(arabic ? tier.periodAr : tier.periodEn,
                  style: AppTypography.caption.copyWith(fontSize: 11)),
              const SizedBox(width: 8),
              Text(
                  arabic
                      ? '${_arabicDigits('${features.length}')} مميزات'
                      : '${features.length} features',
                  style: AppTypography.caption.copyWith(fontSize: 11)),
            ],
          ),
          if (rejected) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: const Color(0x14E6171F),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, size: 14, color: AppColors.red),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ScriptText(arabic ? tier.reasonAr! : tier.reasonEn!,
                        style: AppTypography.caption
                            .copyWith(fontSize: 11.5, height: 1.4, color: AppColors.red)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(bool arabic, PreviewStatus status) {
    final (label, color) = switch (status) {
      PreviewStatus.approved => (arabic ? 'معتمدة' : 'Approved', AppColors.greenBright),
      PreviewStatus.pending => (arabic ? 'قيد المراجعة' : 'In review', AppColors.gold),
      PreviewStatus.rejected => (arabic ? 'مرفوضة' : 'Refused', AppColors.red),
      PreviewStatus.retired => (arabic ? 'متوقفة' : 'Retired', AppColors.textDim),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(label,
          style: AppTypography.caption.copyWith(
              fontSize: 10, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

/// The editor with the two languages side by side. A preview only.
class PlanEditorPreview extends StatelessWidget {
  const PlanEditorPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(arabic ? 'خطة جديدة' : 'New tier',
                  style: AppTypography.sectionTitle.copyWith(fontSize: 20)),
              const SizedBox(height: 14),
              _field(arabic ? 'الاسم بالعربي' : 'Name in Arabic', arabic ? '٣ شهور' : '٣ شهور'),
              const SizedBox(height: 10),
              _field(arabic ? 'الاسم بالإنجليزي' : 'Name in English', '3 Months'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(arabic ? 'السعر (جنيه)' : 'Price (EGP)', '1200')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(arabic ? 'المدة' : 'Length', arabic ? '٣ شهور' : '3 months')),
                ],
              ),
              const SizedBox(height: 10),
              _field(arabic ? 'المميزات بالعربي' : 'Features in Arabic',
                  arabic ? '١٢ حصة\nمتابعة أسبوعية\nخطة أكل' : '١٢ حصة\nمتابعة أسبوعية\nخطة أكل',
                  lines: 3),
              const SizedBox(height: 10),
              _field(arabic ? 'المميزات بالإنجليزي' : 'Features in English',
                  '12 sessions\nWeekly follow-up\nNutrition plan',
                  lines: 3),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 14, color: AppColors.gold),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                          arabic
                              ? 'لما تحفظ، الخطة تروح للمراجعة قبل ما تظهر للعملاء.'
                              : 'On save the tier goes to review before clients see it.',
                          style: AppTypography.caption
                              .copyWith(fontSize: 11.5, color: AppColors.textDim)),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(arabic ? 'حفظ وإرسال للمراجعة' : 'Save and send for review',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, String value, {int lines = 1}) {
    return TextField(
      enabled: false,
      maxLines: lines,
      controller: TextEditingController(text: value),
      style: AppTypography.bodyText.copyWith(fontSize: 13.5),
      decoration: InputDecoration(labelText: label),
    );
  }
}
